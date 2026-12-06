package com.mweastwood.twelve_stars.wear.watchfacepush

import android.app.job.JobScheduler
import android.content.Context
import android.content.Intent
import android.os.ParcelFileDescriptor
import android.os.UserManager
import androidx.wear.watchfacepush.WatchFacePushManager
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.io.File
import java.time.LocalDate

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WatchFaceUpdateReceiverTest {
    private fun context(): Context = RuntimeEnvironment.getApplication()

    @Test
    fun onReceive_enqueuesForceUpdateOnPackageReplaced() {
        val enqueued = mutableListOf<Boolean>()
        val receiver = WatchFaceUpdateReceiver(
            isSupportedCheck = { true },
            enqueueSync = { _, force -> enqueued.add(force) },
        )

        receiver.onReceive(context(), Intent(Intent.ACTION_MY_PACKAGE_REPLACED))

        assertEquals(listOf(true), enqueued)
    }

    @Test
    fun onReceive_enqueuesNonForcedSyncOnTimeAndTimezoneChanges() {
        val enqueued = mutableListOf<Boolean>()
        val receiver = WatchFaceUpdateReceiver(
            isSupportedCheck = { true },
            enqueueSync = { _, force -> enqueued.add(force) },
        )

        receiver.onReceive(context(), Intent(Intent.ACTION_TIME_CHANGED))
        receiver.onReceive(context(), Intent(Intent.ACTION_TIMEZONE_CHANGED))

        assertEquals(listOf(false, false), enqueued)
    }

    @Test
    fun onReceive_ignoresUnrelatedOrNullActions() {
        val enqueued = mutableListOf<Boolean>()
        val receiver = WatchFaceUpdateReceiver(
            isSupportedCheck = { true },
            enqueueSync = { _, force -> enqueued.add(force) },
        )

        receiver.onReceive(context(), Intent(Intent.ACTION_BATTERY_LOW))
        receiver.onReceive(context(), Intent())

        assertTrue(enqueued.isEmpty())
    }

    @Test
    fun onReceive_skipsWhenUserLockedInDirectBootOrUnsupported() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(false)

        val enqueuedLocked = mutableListOf<Boolean>()
        WatchFaceUpdateReceiver(
            isSupportedCheck = { true },
            enqueueSync = { _, force -> enqueuedLocked.add(force) },
        ).onReceive(ctx, Intent(Intent.ACTION_MY_PACKAGE_REPLACED))
        assertTrue(enqueuedLocked.isEmpty())

        shadowOf(userManager).setUserUnlocked(true)
        val enqueuedUnsupported = mutableListOf<Boolean>()
        WatchFaceUpdateReceiver(
            isSupportedCheck = { false },
            enqueueSync = { _, force -> enqueuedUnsupported.add(force) },
        ).onReceive(ctx, Intent(Intent.ACTION_MY_PACKAGE_REPLACED))
        assertTrue(enqueuedUnsupported.isEmpty())
    }

    @Test
    fun defaultConstructor_existsForAndroidManifestInstantiation() {
        val receiver = WatchFaceUpdateReceiver::class.java.getDeclaredConstructor().newInstance()
        assertTrue(receiver is WatchFaceUpdateReceiver)
        val service = WatchFaceSyncJobService::class.java.getDeclaredConstructor().newInstance()
        assertTrue(service is WatchFaceSyncJobService)
    }

    @Test
    fun watchFaceSyncJobService_enqueueSchedulesJobAndPreservesForceUpdate() {
        val ctx = context()
        val scheduler = ctx.getSystemService(JobScheduler::class.java)!!
        scheduler.cancelAll()

        WatchFaceSyncJobService.enqueue(ctx, forceUpdate = false)
        val initialJob = scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID)
        assertNotNull(initialJob)
        assertFalse(initialJob!!.extras.getBoolean(WatchFaceSyncJobService.KEY_FORCE_UPDATE, true))

        // A forced update replaces a pending non-forced job.
        WatchFaceSyncJobService.enqueue(ctx, forceUpdate = true)
        val forcedJob = scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID)
        assertNotNull(forcedJob)
        assertTrue(forcedJob!!.extras.getBoolean(WatchFaceSyncJobService.KEY_FORCE_UPDATE, false))

        // A subsequent non-forced enqueue must not downgrade a pending forced job.
        WatchFaceSyncJobService.enqueue(ctx, forceUpdate = false)
        val preservedJob = scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID)
        assertNotNull(preservedJob)
        assertTrue(preservedJob!!.extras.getBoolean(WatchFaceSyncJobService.KEY_FORCE_UPDATE, false))
    }

    @Test
    fun watchFaceSyncJobService_enqueueSkipsWhenLockedInDirectBoot() {
        val ctx = context()
        val scheduler = ctx.getSystemService(JobScheduler::class.java)!!
        scheduler.cancelAll()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(false)

        WatchFaceSyncJobService.enqueue(ctx, forceUpdate = true)

        assertNull(scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID))
    }

    @Test
    fun watchFaceSyncJobService_executeSyncRespectsForceFlagAndGuards() = runBlocking {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)

        val tempFile = File.createTempFile("sync_test_", ".apk", ctx.cacheDir)
        try {
            val installed = mutableListOf(
                WatchFacePushManager.WatchFaceDetails(
                    slotId = "slot-1",
                    versionCode = 1L,
                    packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
                    getMetaDataFunc = { key ->
                        if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
                    },
                ),
            )
            val updatedTokens = mutableListOf<String>()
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
                    updatedTokens.add(validationToken)
                    val updated = WatchFacePushManager.WatchFaceDetails(
                        slotId = slotId,
                        versionCode = 1L,
                        packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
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
                override suspend fun isWatchFaceActive(watchfacePackageName: String) = true
                override suspend fun setWatchFaceAsActive(slotId: String) = Unit
            }
            val controller = WatchFacePushController(
                managerProvider = { manager },
                isSupportedCheck = { true },
                validationTokenProvider = { color -> "token-${WatchFacePushController.themeKeyForColor(color)}" },
                openApkFd = {
                    val pfd = ParcelFileDescriptor.open(
                        tempFile,
                        ParcelFileDescriptor.MODE_READ_ONLY,
                    )
                    pfd to { runCatching { pfd.close() } }
                },
                bundledVersionCodeProvider = { 1L },
            )
            // First Sunday of Advent 2026 (2026-11-29) is purple in liturgical_calendar.json.
            val adventDate = LocalDate.of(2026, 11, 29)

            // Non-forced sync updates green -> purple.
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = false,
                controller = controller,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple"), updatedTokens)

            // Second non-forced sync is a no-op since purple is already installed.
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = false,
                controller = controller,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple"), updatedTokens)

            // Forced sync pushes again even when color already matches.
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = true,
                controller = controller,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple", "token-purple"), updatedTokens)

            // Locked in Direct Boot skips completely.
            shadowOf(userManager).setUserUnlocked(false)
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = true,
                controller = controller,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple", "token-purple"), updatedTokens)
        } finally {
            tempFile.delete()
        }
    }
}
