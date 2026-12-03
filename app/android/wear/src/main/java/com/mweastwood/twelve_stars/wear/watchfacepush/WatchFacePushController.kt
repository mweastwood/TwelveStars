package com.mweastwood.twelve_stars.wear.watchfacepush

import android.content.Context
import android.os.ParcelFileDescriptor
import android.util.Log
import androidx.wear.watchfacepush.WatchFacePushManager
import androidx.wear.watchfacepush.WatchFacePushManagerFactory
import com.mweastwood.twelve_stars.wear.R
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File

sealed interface WatchFacePushOutcome {
    data object Activated : WatchFacePushOutcome
    data object AlreadyActive : WatchFacePushOutcome
    data class InstalledPickInGallery(val detail: String? = null) : WatchFacePushOutcome
    data class Failed(val reason: String) : WatchFacePushOutcome
}

/**
 * Coordinates installing, updating, and activating the bundled Twelve Stars
 * Watch Face Format APK via Wear OS 6+ Watch Face Push, defaulting the watch face
 * theme to the current liturgical color.
 */
class WatchFacePushController(
    private val managerProvider: () -> WatchFacePushManager,
    private val isSupportedCheck: () -> Boolean,
    private val validationTokenProvider: (LiturgicalColor) -> String,
    private val openApkFd: (LiturgicalColor) -> Pair<ParcelFileDescriptor, () -> Unit>,
    private val bundledVersionCodeProvider: () -> Long = { 1L },
) {
    constructor(context: Context) : this(
        managerProvider = {
            WatchFacePushManagerFactory.createWatchFacePushManager(context.applicationContext)
        },
        isSupportedCheck = {
            runCatching { WatchFacePushManagerFactory.isSupported() }.getOrDefault(false)
        },
        validationTokenProvider = { color ->
            context.applicationContext.getString(tokenResForColor(color))
        },
        openApkFd = { color ->
            val appContext = context.applicationContext
            sweepStaleTempApks(appContext.cacheDir)
            val assetName = assetNameForColor(color)
            val tempFile = File.createTempFile(TEMP_APK_PREFIX, TEMP_APK_SUFFIX, appContext.cacheDir)
            try {
                appContext.assets.open(assetName).use { input ->
                    tempFile.outputStream().use { output ->
                        input.copyTo(output)
                    }
                }
                val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                pfd to {
                    runCatching { pfd.close() }
                    tempFile.delete()
                }
            } catch (e: Exception) {
                tempFile.delete()
                throw e
            }
        },
        bundledVersionCodeProvider = {
            runCatching {
                context.applicationContext.resources
                    .getInteger(R.integer.bundled_watchface_version_code)
                    .toLong()
            }.getOrDefault(1L)
        },
    )

    fun isSupported(): Boolean = isSupportedCheck()

    suspend fun isBundledWatchFaceActive(): Boolean = withContext(Dispatchers.IO) {
        if (!isSupported()) return@withContext false
        syncMutex.withLock {
            try {
                val manager = managerProvider()
                val details = manager.listWatchFaces().installedWatchFaceDetails.firstOrNull()
                    ?: return@withLock false
                manager.isWatchFaceActive(details.packageName)
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                false
            }
        }
    }

    /**
     * Lightweight read-only check for whether the currently installed watch face APK
     * needs an update because its [META_LITURGICAL_THEME] differs from [color] or its
     * versionCode lags behind the bundled watch face APK.
     */
    suspend fun needsSync(color: LiturgicalColor): Boolean = withContext(Dispatchers.IO) {
        if (!isSupported()) return@withContext false
        syncMutex.withLock {
            try {
                val manager = managerProvider()
                val existing = manager.listWatchFaces().installedWatchFaceDetails.firstOrNull()
                    ?: return@withLock false
                needsSyncLocked(existing, color)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Failed to inspect installed watch face state", e)
                false
            }
        }
    }

    private fun needsSyncLocked(
        existing: WatchFacePushManager.WatchFaceDetails,
        color: LiturgicalColor,
    ): Boolean {
        val targetTheme = themeKeyForColor(color)
        val installedTheme = installedThemeKey(existing)
        val bundledVersionCode = bundledVersionCodeProvider()
        return installedTheme != targetTheme || existing.versionCode < bundledVersionCode
    }

    suspend fun installOrUpdateWatchFace(
        color: LiturgicalColor = LiturgicalColor.GREEN,
    ): WatchFacePushManager.WatchFaceDetails =
        withContext(Dispatchers.IO) {
            syncMutex.withLock {
                val manager = managerProvider()
                installOrUpdateWatchFaceLocked(manager, color, manager.listWatchFaces())
            }
        }

    private suspend fun installOrUpdateWatchFaceLocked(
        manager: WatchFacePushManager,
        color: LiturgicalColor,
        response: WatchFacePushManager.ListWatchFacesResponse,
    ): WatchFacePushManager.WatchFaceDetails {
        val token = validationTokenProvider(color)
        require(token.isNotBlank()) { "Watch face validation token is blank" }

        val existing = response.installedWatchFaceDetails.firstOrNull()
        val (pfd, cleanup) = openApkFd(color)
        try {
            return when {
                existing != null -> manager.updateWatchFace(existing.slotId, pfd, token)
                response.remainingSlotCount > 0 -> manager.addWatchFace(pfd, token)
                else -> throw IllegalStateException("No Watch Face Push slots available")
            }
        } finally {
            cleanup()
        }
    }

    /**
     * Checks the actually installed watch face APK's [META_LITURGICAL_THEME] property and
     * versionCode, pushing the matching color variant only when it differs (or when [force] is true).
     *
     * Returns `true` if the watch face slot was updated, `false` if no update was needed or
     * if the push could not be completed.
     */
    suspend fun syncColorIfInstalled(
        color: LiturgicalColor,
        force: Boolean = false,
    ): Boolean =
        withContext(Dispatchers.IO) {
            if (!isSupported()) return@withContext false
            syncMutex.withLock {
                try {
                    val manager = managerProvider()
                    val existing = manager.listWatchFaces().installedWatchFaceDetails.firstOrNull()
                        ?: return@withLock false
                    if (!force && !needsSyncLocked(existing, color)) {
                        return@withLock false
                    }
                    val token = validationTokenProvider(color)
                    if (token.isBlank()) return@withLock false
                    val (pfd, cleanup) = openApkFd(color)
                    try {
                        manager.updateWatchFace(existing.slotId, pfd, token)
                        true
                    } finally {
                        cleanup()
                    }
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.w(TAG, "Failed to sync watch face color to $color", e)
                    false
                }
            }
        }

    suspend fun installAndActivate(
        canSetActive: Boolean,
        color: LiturgicalColor = LiturgicalColor.GREEN,
    ): WatchFacePushOutcome =
        withContext(Dispatchers.IO) {
            if (!isSupported()) {
                return@withContext WatchFacePushOutcome.Failed("Requires Wear OS 6+")
            }
            syncMutex.withLock {
                try {
                    val manager = managerProvider()
                    val response = manager.listWatchFaces()
                    val existingBefore = response.installedWatchFaceDetails.firstOrNull()
                    // Per Watch Face Push guidance, check active state before updateWatchFace()
                    // because the system swap finishes asynchronously.
                    val wasAlreadyActive = existingBefore != null &&
                        manager.isWatchFaceActive(existingBefore.packageName)
                    val details = installOrUpdateWatchFaceLocked(manager, color, response)
                    if (wasAlreadyActive) {
                        return@withLock WatchFacePushOutcome.AlreadyActive
                    }
                    if (existingBefore == null && manager.isWatchFaceActive(details.packageName)) {
                        return@withLock WatchFacePushOutcome.AlreadyActive
                    }
                    if (!canSetActive) {
                        return@withLock WatchFacePushOutcome.InstalledPickInGallery("Permission denied")
                    }
                    try {
                        manager.setWatchFaceAsActive(details.slotId)
                        WatchFacePushOutcome.Activated
                    } catch (e: WatchFacePushManager.SetWatchFaceAsActiveException) {
                        // System limits automatic activation; the watch face is installed in the gallery.
                        WatchFacePushOutcome.InstalledPickInGallery("Set active code ${e.errorCode}")
                    } catch (_: SecurityException) {
                        WatchFacePushOutcome.InstalledPickInGallery("Set active permission")
                    }
                } catch (e: CancellationException) {
                    throw e
                } catch (e: WatchFacePushManager.AddWatchFaceException) {
                    WatchFacePushOutcome.Failed("Add error ${e.errorCode}")
                } catch (e: WatchFacePushManager.UpdateWatchFaceException) {
                    WatchFacePushOutcome.Failed("Update error ${e.errorCode}")
                } catch (e: Exception) {
                    WatchFacePushOutcome.Failed(e.message ?: "Unable to install watch face")
                }
            }
        }

    companion object {
        private const val TAG = "WatchFacePushController"
        private const val TEMP_APK_PREFIX = "twelve_stars_wf_"
        private const val TEMP_APK_SUFFIX = ".apk"
        const val DEFAULT_WATCHFACE_ASSET = "default_watchface.apk"
        const val META_LITURGICAL_THEME = "com.mweastwood.twelve_stars.liturgical_theme"
        const val PERMISSION_SET_ACTIVE =
            "com.google.wear.permission.SET_PUSHED_WATCH_FACE_AS_ACTIVE"

        private val syncMutex = Mutex()

        internal fun sweepStaleTempApks(cacheDir: File) {
            runCatching {
                cacheDir.listFiles { _, name ->
                    name.startsWith(TEMP_APK_PREFIX) && name.endsWith(TEMP_APK_SUFFIX)
                }?.forEach { it.delete() }
            }
        }

        internal fun installedThemeKey(details: WatchFacePushManager.WatchFaceDetails): String? =
            runCatching { details.getMetaData(META_LITURGICAL_THEME).invoke().firstOrNull() }
                .getOrNull()
                ?.trim()
                ?.lowercase()
                ?.takeIf { it.isNotEmpty() }

        fun themeKeyForColor(color: LiturgicalColor): String = when (color) {
            LiturgicalColor.GREEN -> "green"
            LiturgicalColor.PURPLE -> "purple"
            LiturgicalColor.RED -> "red"
            LiturgicalColor.WHITE -> "white"
            LiturgicalColor.ROSE -> "rose"
        }

        fun assetNameForColor(color: LiturgicalColor): String =
            "watchface_${themeKeyForColor(color)}.apk"

        fun tokenResForColor(color: LiturgicalColor): Int = when (color) {
            LiturgicalColor.GREEN -> R.string.wf_token_green
            LiturgicalColor.PURPLE -> R.string.wf_token_purple
            LiturgicalColor.RED -> R.string.wf_token_red
            LiturgicalColor.WHITE -> R.string.wf_token_white
            LiturgicalColor.ROSE -> R.string.wf_token_rose
        }
    }
}
