package com.mweastwood.twelve_stars.wear

import android.content.pm.PackageManager
import android.os.Looper
import android.os.ParcelFileDescriptor
import androidx.wear.watchfacepush.WatchFacePushManager
import com.mweastwood.twelve_stars.wear.watchfacepush.WatchFacePushController
import kotlinx.coroutines.CompletableDeferred
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class MainActivityWatchFaceTest {
    @After
    fun tearDown() {
        MainActivity.watchFacePushControllerFactory = { WatchFacePushController(it) }
    }

    private fun drainMainUntil(timeoutMs: Long = 3_000L, predicate: () -> Boolean) {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (!predicate() && System.currentTimeMillis() < deadline) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
        shadowOf(Looper.getMainLooper()).idle()
    }

    private fun openTempFd(tempFile: File): Pair<ParcelFileDescriptor, () -> Unit> {
        val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
        return pfd to { runCatching { pfd.close() } }
    }

    @Test
    fun refreshWatchFaceStatus_autoSyncsInstalledMismatchAndRecoversToUpdateButtonOnFailure() {
        val tempFile = File.createTempFile("main_wf_test_", ".apk", RuntimeEnvironment.getApplication().cacheDir)
        try {
            val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
            val installed = mutableListOf(
                WatchFacePushManager.WatchFaceDetails(
                    slotId = "slot-1",
                    versionCode = 1L,
                    packageName = pkg,
                    getMetaDataFunc = { emptyList() }, // forces needsSync = true regardless of today's color
                ),
            )
            var failUpdate = true
            var updateCalls = 0
            val manager = object : WatchFacePushManager {
                override suspend fun listWatchFaces() =
                    WatchFacePushManager.ListWatchFacesResponse(installed.toList(), 0)
                override suspend fun removeWatchFace(slotId: String) = Unit
                override suspend fun addWatchFace(
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails = error("unexpected add")
                override suspend fun updateWatchFace(
                    slotId: String,
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails {
                    updateCalls++
                    if (failUpdate) {
                        throw WatchFacePushManager.UpdateWatchFaceException(
                            WatchFacePushManager.UpdateWatchFaceException.ERROR_UNKNOWN,
                            RuntimeException("transient error"),
                        )
                    }
                    val updated = WatchFacePushManager.WatchFaceDetails(
                        slotId = slotId,
                        versionCode = 2L,
                        packageName = pkg,
                        getMetaDataFunc = { key ->
                            if (key == WatchFacePushController.META_LITURGICAL_THEME) {
                                listOf(validationToken.removePrefix("token-"))
                            } else {
                                emptyList()
                            }
                        },
                    )
                    installed[0] = updated
                    return updated
                }
                override suspend fun isWatchFaceActive(watchfacePackageName: String) =
                    watchfacePackageName == pkg
                override suspend fun setWatchFaceAsActive(slotId: String) = Unit
            }

            MainActivity.watchFacePushControllerFactory = {
                WatchFacePushController(
                    managerProvider = { manager },
                    isSupportedCheck = { true },
                    validationTokenProvider = { color -> "token-${WatchFacePushController.themeKeyForColor(color)}" },
                    openApkFd = { openTempFd(tempFile) },
                    bundledVersionCodeProvider = { 2L },
                )
            }

            // Deny SET_PUSHED_WATCH_FACE_AS_ACTIVE to also verify Update Watch Face skips the prompt.
            shadowOf(RuntimeEnvironment.getApplication()).denyPermissions(
                WatchFacePushController.PERMISSION_SET_ACTIVE,
            )

            val activity = Robolectric.buildActivity(MainActivity::class.java).setup().get()
            var permissionPrompts = 0
            activity.permissionRequester = { permissionPrompts++ }

            drainMainUntil {
                !activity.watchFaceBusyState &&
                    activity.watchFaceButtonLabelState == MainActivity.LABEL_UPDATE_WATCH_FACE
            }

            assertFalse(activity.watchFaceBusyState)
            assertFalse(activity.watchFaceActiveState)
            assertEquals(MainActivity.LABEL_UPDATE_WATCH_FACE, activity.watchFaceButtonLabelState)
            assertEquals(
                "Update error ${WatchFacePushManager.UpdateWatchFaceException.ERROR_UNKNOWN}",
                activity.watchFaceStatusDetailState,
            )
            assertEquals(1, updateCalls)

            // Tapping "Update Watch Face" for an already-active watch face must NOT prompt for permission.
            failUpdate = false
            activity.onSetWatchFaceClicked()
            drainMainUntil {
                !activity.watchFaceBusyState &&
                    activity.watchFaceButtonLabelState == MainActivity.LABEL_WATCH_FACE_ACTIVE
            }

            assertEquals(0, permissionPrompts)
            assertTrue(activity.watchFaceActiveState)
            assertEquals(MainActivity.LABEL_WATCH_FACE_ACTIVE, activity.watchFaceButtonLabelState)
            assertNull(activity.watchFaceStatusDetailState)
            assertEquals(2, updateCalls)
        } finally {
            tempFile.delete()
        }
    }

    @Test
    fun onSetWatchFaceClicked_cancelsInFlightInspectPreventsDoublePromptAndRunsOnPermissionResult() {
        val tempFile = File.createTempFile("main_perm_race_", ".apk", RuntimeEnvironment.getApplication().cacheDir)
        try {
            val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
            val inspectListStarted = CompletableDeferred<Unit>()
            val releaseInspectList = CompletableDeferred<Unit>()
            var firstListCall = true
            var activePackage: String? = null
            val installed = mutableListOf(
                WatchFacePushManager.WatchFaceDetails(
                    slotId = "slot-1",
                    versionCode = 1L,
                    packageName = pkg,
                    getMetaDataFunc = { emptyList() },
                ),
            )
            val manager = object : WatchFacePushManager {
                override suspend fun listWatchFaces(): WatchFacePushManager.ListWatchFacesResponse {
                    if (firstListCall) {
                        firstListCall = false
                        inspectListStarted.complete(Unit)
                        releaseInspectList.await()
                    }
                    return WatchFacePushManager.ListWatchFacesResponse(installed.toList(), 0)
                }
                override suspend fun removeWatchFace(slotId: String) = Unit
                override suspend fun addWatchFace(
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails = error("unexpected add")
                override suspend fun updateWatchFace(
                    slotId: String,
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails = installed.first()
                override suspend fun isWatchFaceActive(watchfacePackageName: String) =
                    activePackage == watchfacePackageName
                override suspend fun setWatchFaceAsActive(slotId: String) {
                    activePackage = pkg
                }
            }

            MainActivity.watchFacePushControllerFactory = {
                WatchFacePushController(
                    managerProvider = { manager },
                    isSupportedCheck = { true },
                    validationTokenProvider = { color -> "token-${WatchFacePushController.themeKeyForColor(color)}" },
                    openApkFd = { openTempFd(tempFile) },
                    bundledVersionCodeProvider = { 2L },
                )
            }

            shadowOf(RuntimeEnvironment.getApplication()).denyPermissions(
                WatchFacePushController.PERMISSION_SET_ACTIVE,
            )

            val controller = Robolectric.buildActivity(MainActivity::class.java).create().start()
            val activity = controller.get()
            var permissionPrompts = 0
            activity.permissionRequester = { permissionPrompts++ }

            controller.resume()
            drainMainUntil { inspectListStarted.isCompleted }

            // User taps "Set Watch Face" twice while inspectStatus is still suspended.
            activity.onSetWatchFaceClicked()
            activity.onSetWatchFaceClicked()
            assertEquals("Rapid taps must only launch one permission prompt", 1, permissionPrompts)
            assertTrue(activity.requestingSetActivePermission)

            // Even if the initial listWatchFaces were released now, refreshStatusJob was cancelled
            // and must not start an overlapping auto-sync while the permission dialog is open.
            releaseInspectList.complete(Unit)
            shadowOf(Looper.getMainLooper()).idle()
            assertFalse(activity.watchFaceBusyState)

            // User grants permission -> installAndActivate runs and activates the watch face.
            shadowOf(RuntimeEnvironment.getApplication()).grantPermissions(
                WatchFacePushController.PERMISSION_SET_ACTIVE,
            )
            activity.onSetActivePermissionResult(granted = true)
            drainMainUntil {
                !activity.watchFaceBusyState &&
                    activity.watchFaceButtonLabelState == MainActivity.LABEL_WATCH_FACE_ACTIVE
            }

            assertFalse(activity.requestingSetActivePermission)
            assertTrue(activity.watchFaceActiveState)
            assertEquals(MainActivity.LABEL_WATCH_FACE_ACTIVE, activity.watchFaceButtonLabelState)
            assertEquals(
                PackageManager.PERMISSION_GRANTED,
                activity.checkSelfPermission(WatchFacePushController.PERMISSION_SET_ACTIVE),
            )
        } finally {
            tempFile.delete()
        }
    }
}
