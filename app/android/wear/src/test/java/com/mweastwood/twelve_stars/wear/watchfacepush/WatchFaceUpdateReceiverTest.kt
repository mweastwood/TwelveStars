package com.mweastwood.twelve_stars.wear.watchfacepush

import android.content.Context
import android.content.Intent
import android.os.UserManager
import androidx.work.Configuration
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.testing.SynchronousExecutor
import androidx.work.testing.WorkManagerTestInitHelper
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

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
    }

    @Test
    fun watchFaceSyncWorker_enqueueSchedulesUniqueWork() {
        val ctx = context()
        val config = Configuration.Builder()
            .setExecutor(SynchronousExecutor())
            .build()
        WorkManagerTestInitHelper.initializeTestWorkManager(ctx, config)

        WatchFaceSyncWorker.enqueue(ctx, forceUpdate = true)

        val workInfos = WorkManager.getInstance(ctx)
            .getWorkInfosForUniqueWork(WatchFaceSyncWorker.UNIQUE_WORK_NAME)
            .get()
        assertEquals(1, workInfos.size)
        assertTrue(
            workInfos.single().state in setOf(
                WorkInfo.State.ENQUEUED,
                WorkInfo.State.RUNNING,
                WorkInfo.State.SUCCEEDED,
            ),
        )
    }

    @Test
    fun watchFaceSyncWorker_enqueueSkipsWhenLockedInDirectBoot() {
        val ctx = context()
        val config = Configuration.Builder()
            .setExecutor(SynchronousExecutor())
            .build()
        WorkManagerTestInitHelper.initializeTestWorkManager(ctx, config)
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(false)

        WatchFaceSyncWorker.enqueue(ctx, forceUpdate = true)

        val workInfos = WorkManager.getInstance(ctx)
            .getWorkInfosForUniqueWork(WatchFaceSyncWorker.UNIQUE_WORK_NAME)
            .get()
        assertTrue(workInfos.isEmpty())
    }
}
