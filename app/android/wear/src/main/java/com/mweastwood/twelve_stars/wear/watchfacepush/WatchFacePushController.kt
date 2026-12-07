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
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import java.io.File
import kotlin.coroutines.coroutineContext

sealed interface WatchFacePushOutcome {
    data object Activated : WatchFacePushOutcome
    data object AlreadyActive : WatchFacePushOutcome
    data class InstalledPickInGallery(val detail: String? = null) : WatchFacePushOutcome
    data class Failed(val reason: String) : WatchFacePushOutcome
}

data class WatchFaceStatus(
    val isInstalled: Boolean,
    val isActive: Boolean,
    val needsSync: Boolean,
    val installedTheme: String? = null,
    val errorDetail: String? = null,
)

sealed interface WatchFaceSyncOutcome {
    data object Updated : WatchFaceSyncOutcome
    data object UpToDate : WatchFaceSyncOutcome
    data object NotInstalled : WatchFaceSyncOutcome
    data class Failed(val reason: String, val retryable: Boolean = true) : WatchFaceSyncOutcome
}

private class StepTimeoutException(val step: String) : Exception("Timed out: $step")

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
    private val queryTimeoutMs: Long = DEFAULT_QUERY_TIMEOUT_MS,
    private val pushTimeoutMs: Long = DEFAULT_PUSH_TIMEOUT_MS,
    private val lockTimeoutMs: Long = DEFAULT_LOCK_TIMEOUT_MS,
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

    private suspend fun <T> withSyncLock(block: suspend () -> T): T {
        var locked = false
        try {
            try {
                withTimeout(lockTimeoutMs) {
                    syncMutex.lock()
                    locked = true
                }
            } catch (_: TimeoutCancellationException) {
                if (locked) {
                    syncMutex.unlock()
                    locked = false
                }
                coroutineContext.ensureActive()
                val active = currentStep
                throw StepTimeoutException(if (active != null) "busy ($active)" else "busy")
            }
            return block()
        } finally {
            if (locked) {
                currentStep = null
                syncMutex.unlock()
            }
        }
    }

    private suspend fun <T> withStepTimeout(
        step: String,
        timeoutMs: Long,
        block: suspend () -> T,
    ): T {
        currentStep = step
        return try {
            withTimeout(timeoutMs) {
                block()
            }
        } catch (_: TimeoutCancellationException) {
            // Convert only timeouts triggered by this step; preserve parent coroutine cancellation.
            coroutineContext.ensureActive()
            throw StepTimeoutException(step)
        } finally {
            currentStep = null
        }
    }

    /**
     * Queries the current watch face slot, active state, and whether a liturgical color or
     * version update is needed in a single bounded, serialized call.
     */
    suspend fun inspectStatus(targetColor: LiturgicalColor): WatchFaceStatus = withContext(Dispatchers.IO) {
        if (!isSupported()) {
            return@withContext WatchFaceStatus(isInstalled = false, isActive = false, needsSync = false)
        }
        try {
            withSyncLock {
                val manager = managerProvider()
                val existing = withStepTimeout("list", queryTimeoutMs) {
                    manager.listWatchFaces()
                }.installedWatchFaceDetails.firstOrNull()
                    ?: return@withSyncLock WatchFaceStatus(
                        isInstalled = false,
                        isActive = false,
                        needsSync = false,
                    )
                var activeCheckError: String? = null
                val active = try {
                    withStepTimeout("active", queryTimeoutMs) {
                        manager.isWatchFaceActive(existing.packageName)
                    }
                } catch (e: WatchFacePushManager.IsWatchFaceActiveException) {
                    Log.w(TAG, "Failed to query watch face active state (code=${e.errorCode})", e)
                    false
                } catch (e: StepTimeoutException) {
                    Log.w(TAG, "Timed out querying watch face active state", e)
                    activeCheckError = formatError(e)
                    false
                }
                val needsSync = needsSyncLocked(existing, targetColor)
                WatchFaceStatus(
                    isInstalled = true,
                    isActive = active,
                    needsSync = needsSync,
                    installedTheme = installedThemeKey(existing),
                    errorDetail = if (needsSync) null else activeCheckError,
                )
            }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Failed to inspect watch face status", e)
            WatchFaceStatus(
                isInstalled = false,
                isActive = false,
                needsSync = false,
                errorDetail = formatError(e),
            )
        }
    }

    suspend fun isBundledWatchFaceActive(): Boolean = withContext(Dispatchers.IO) {
        if (!isSupported()) return@withContext false
        try {
            withSyncLock {
                val manager = managerProvider()
                val details = withStepTimeout("list", queryTimeoutMs) {
                    manager.listWatchFaces()
                }.installedWatchFaceDetails.firstOrNull()
                    ?: return@withSyncLock false
                withStepTimeout("active", queryTimeoutMs) {
                    manager.isWatchFaceActive(details.packageName)
                }
            }
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Lightweight read-only check for whether the currently installed watch face APK
     * needs an update because its [META_LITURGICAL_THEME] differs from [color] or its
     * versionCode lags behind the bundled watch face APK.
     */
    suspend fun needsSync(color: LiturgicalColor): Boolean = withContext(Dispatchers.IO) {
        if (!isSupported()) return@withContext false
        try {
            withSyncLock {
                val manager = managerProvider()
                val existing = withStepTimeout("list", queryTimeoutMs) {
                    manager.listWatchFaces()
                }.installedWatchFaceDetails.firstOrNull()
                    ?: return@withSyncLock false
                needsSyncLocked(existing, color)
            }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Failed to inspect installed watch face state", e)
            false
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
            withSyncLock {
                val manager = managerProvider()
                val response = withStepTimeout("list", queryTimeoutMs) {
                    manager.listWatchFaces()
                }
                installOrUpdateWatchFaceLocked(manager, color, response)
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
                existing != null -> withStepTimeout("update", pushTimeoutMs) {
                    manager.updateWatchFace(existing.slotId, pfd, token)
                }
                response.remainingSlotCount > 0 -> withStepTimeout("add", pushTimeoutMs) {
                    manager.addWatchFace(pfd, token)
                }
                else -> throw IllegalStateException("No Watch Face Push slots available")
            }
        } finally {
            cleanup()
        }
    }

    /**
     * Checks the actually installed watch face APK's [META_LITURGICAL_THEME] property and
     * versionCode, pushing the matching color variant only when it differs (or when [force] is true).
     */
    suspend fun syncColorIfInstalledDetailed(
        color: LiturgicalColor,
        force: Boolean = false,
    ): WatchFaceSyncOutcome =
        withContext(Dispatchers.IO) {
            if (!isSupported()) return@withContext WatchFaceSyncOutcome.NotInstalled
            try {
                withSyncLock {
                    val manager = managerProvider()
                    val existing = withStepTimeout("list", queryTimeoutMs) {
                        manager.listWatchFaces()
                    }.installedWatchFaceDetails.firstOrNull()
                        ?: return@withSyncLock WatchFaceSyncOutcome.NotInstalled
                    if (!force && !needsSyncLocked(existing, color)) {
                        return@withSyncLock WatchFaceSyncOutcome.UpToDate
                    }
                    val token = validationTokenProvider(color)
                    if (token.isBlank()) {
                        return@withSyncLock WatchFaceSyncOutcome.Failed(
                            reason = "Missing validation token",
                            retryable = false,
                        )
                    }
                    val (pfd, cleanup) = openApkFd(color)
                    try {
                        withStepTimeout("update", pushTimeoutMs) {
                            manager.updateWatchFace(existing.slotId, pfd, token)
                        }
                        WatchFaceSyncOutcome.Updated
                    } finally {
                        cleanup()
                    }
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Failed to sync watch face color to $color", e)
                WatchFaceSyncOutcome.Failed(
                    reason = formatError(e),
                    retryable = isRetryableError(e),
                )
            }
        }

    /**
     * Convenience wrapper returning `true` if the watch face slot was updated.
     */
    suspend fun syncColorIfInstalled(
        color: LiturgicalColor,
        force: Boolean = false,
    ): Boolean = syncColorIfInstalledDetailed(color, force) == WatchFaceSyncOutcome.Updated

    suspend fun installAndActivate(
        canSetActive: Boolean,
        color: LiturgicalColor = LiturgicalColor.GREEN,
    ): WatchFacePushOutcome =
        withContext(Dispatchers.IO) {
            if (!isSupported()) {
                return@withContext WatchFacePushOutcome.Failed("Requires Wear OS 6+")
            }
            try {
                withSyncLock {
                    val manager = managerProvider()
                    val response = withStepTimeout("list", queryTimeoutMs) {
                        manager.listWatchFaces()
                    }
                    val existingBefore = response.installedWatchFaceDetails.firstOrNull()
                    // Per Watch Face Push guidance, check active state before updateWatchFace()
                    // because the system swap finishes asynchronously.
                    val wasAlreadyActive = if (existingBefore != null) {
                        try {
                            withStepTimeout("active", queryTimeoutMs) {
                                manager.isWatchFaceActive(existingBefore.packageName)
                            }
                        } catch (e: WatchFacePushManager.IsWatchFaceActiveException) {
                            Log.w(TAG, "Failed pre-update active check (code=${e.errorCode})", e)
                            false
                        } catch (e: StepTimeoutException) {
                            Log.w(TAG, "Timed out pre-update active check", e)
                            false
                        }
                    } else {
                        false
                    }
                    val details = installOrUpdateWatchFaceLocked(manager, color, response)
                    if (wasAlreadyActive) {
                        return@withSyncLock WatchFacePushOutcome.AlreadyActive
                    }
                    if (existingBefore == null) {
                        val activeAfterAdd = try {
                            withStepTimeout("active", queryTimeoutMs) {
                                manager.isWatchFaceActive(details.packageName)
                            }
                        } catch (e: WatchFacePushManager.IsWatchFaceActiveException) {
                            Log.w(TAG, "Failed post-add active check (code=${e.errorCode})", e)
                            false
                        } catch (e: StepTimeoutException) {
                            Log.w(TAG, "Timed out post-add active check", e)
                            false
                        }
                        if (activeAfterAdd) {
                            return@withSyncLock WatchFacePushOutcome.AlreadyActive
                        }
                    }
                    if (!canSetActive) {
                        return@withSyncLock WatchFacePushOutcome.InstalledPickInGallery("Permission denied")
                    }
                    try {
                        withStepTimeout("activate", queryTimeoutMs) {
                            manager.setWatchFaceAsActive(details.slotId)
                        }
                        WatchFacePushOutcome.Activated
                    } catch (e: WatchFacePushManager.SetWatchFaceAsActiveException) {
                        // System limits automatic activation; the watch face is installed in the gallery.
                        WatchFacePushOutcome.InstalledPickInGallery("Set active code ${e.errorCode}")
                    } catch (_: SecurityException) {
                        WatchFacePushOutcome.InstalledPickInGallery("Set active permission")
                    } catch (e: StepTimeoutException) {
                        // Watch face APK is already installed in the picker; surface timeout without claiming install failed.
                        WatchFacePushOutcome.InstalledPickInGallery(formatError(e))
                    }
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Failed to install/activate watch face ($color)", e)
                WatchFacePushOutcome.Failed(formatError(e))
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

        internal const val DEFAULT_QUERY_TIMEOUT_MS = 10_000L
        internal const val DEFAULT_PUSH_TIMEOUT_MS = 25_000L
        internal const val DEFAULT_LOCK_TIMEOUT_MS = 30_000L

        private val syncMutex = Mutex()
        @Volatile
        private var currentStep: String? = null

        private fun formatError(e: Exception): String = when (e) {
            is StepTimeoutException -> e.message ?: "Timed out"
            is WatchFacePushManager.AddWatchFaceException -> "Add error ${e.errorCode}"
            is WatchFacePushManager.UpdateWatchFaceException -> "Update error ${e.errorCode}"
            is WatchFacePushManager.ListWatchFacesException -> "List error ${e.errorCode}"
            is WatchFacePushManager.IsWatchFaceActiveException -> "Active check error ${e.errorCode}"
            else -> e.message?.takeIf { it.isNotBlank() } ?: "Unable to install watch face"
        }

        private fun isRetryableError(e: Exception): Boolean = when (e) {
            is IllegalArgumentException,
            is IllegalStateException,
            is SecurityException,
            -> false
            is WatchFacePushManager.UpdateWatchFaceException -> when (e.errorCode) {
                WatchFacePushManager.UpdateWatchFaceException.ERROR_INVALID_VALIDATION_TOKEN,
                WatchFacePushManager.UpdateWatchFaceException.ERROR_MALFORMED_WATCHFACE_APK,
                WatchFacePushManager.UpdateWatchFaceException.ERROR_INVALID_PACKAGE_NAME,
                WatchFacePushManager.UpdateWatchFaceException.ERROR_UNEXPECTED_CONTENT,
                -> false
                else -> true
            }
            else -> true
        }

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
