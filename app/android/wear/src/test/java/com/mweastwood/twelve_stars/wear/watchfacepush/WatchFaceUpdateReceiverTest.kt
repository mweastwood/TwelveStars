package com.mweastwood.twelve_stars.wear.watchfacepush

import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.content.Context
import android.content.Intent
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PersistableBundle
import android.os.UserManager
import androidx.wear.watchfacepush.WatchFacePushManager
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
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
import java.io.IOException
import java.time.LocalDate

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WatchFaceUpdateReceiverTest {
    private fun context(): Context = RuntimeEnvironment.getApplication()

    private fun newJobParams(forceUpdate: Boolean): JobParameters {
        val extras = PersistableBundle().apply {
            putBoolean(WatchFaceSyncJobService.KEY_FORCE_UPDATE, forceUpdate)
        }
        val ctor = JobParameters::class.java.declaredConstructors.firstOrNull {
            it.parameterTypes.contains(PersistableBundle::class.java)
        } ?: error("Could not locate JobParameters constructor")
        ctor.isAccessible = true
        val extrasIdx = ctor.parameterTypes.indexOfFirst { it == PersistableBundle::class.java }
        val jobIdIdx = ctor.parameterTypes.indexOfFirst { it == Int::class.javaPrimitiveType }
        val args = Array<Any?>(ctor.parameterTypes.size) { index ->
            when {
                index == jobIdIdx -> WatchFaceSyncJobService.JOB_ID
                index == extrasIdx -> extras
                ctor.parameterTypes[index] == Boolean::class.javaPrimitiveType -> false
                ctor.parameterTypes[index] == Int::class.javaPrimitiveType -> 0
                ctor.parameterTypes[index] == Long::class.javaPrimitiveType -> 0L
                else -> null
            }
        }
        return ctor.newInstance(*args) as JobParameters
    }

    private fun drainMainUntil(timeoutMs: Long = 2_000L, predicate: () -> Boolean) {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (!predicate() && System.currentTimeMillis() < deadline) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
        shadowOf(Looper.getMainLooper()).idle()
    }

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
    fun watchFaceSyncJobService_enqueueIfNeededSchedulesOnlyWhenSyncRequired() = runBlocking {
        val ctx = context()
        val scheduler = ctx.getSystemService(JobScheduler::class.java)!!
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        scheduler.cancelAll()

        val tempFile = File.createTempFile("enqueue_if_needed_", ".apk", ctx.cacheDir)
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
            val controller = createController(tempFile, installed, mutableListOf(), supported = true)

            // Installed theme matches target -> no job scheduled.
            WatchFaceSyncJobService.enqueueIfNeeded(ctx, LiturgicalColor.GREEN) { controller }
            assertNull(scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID))

            // Installed theme differs from target -> non-forced job scheduled.
            WatchFaceSyncJobService.enqueueIfNeeded(ctx, LiturgicalColor.PURPLE) { controller }
            val scheduled = scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID)
            assertNotNull(scheduled)
            assertFalse(scheduled!!.extras.getBoolean(WatchFaceSyncJobService.KEY_FORCE_UPDATE, true))

            // Direct Boot locked -> skipped.
            scheduler.cancelAll()
            shadowOf(userManager).setUserUnlocked(false)
            WatchFaceSyncJobService.enqueueIfNeeded(ctx, LiturgicalColor.PURPLE) { controller }
            assertNull(scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID))
        } finally {
            tempFile.delete()
        }
    }

    @Test
    fun watchFaceSyncJobService_onStartJobSucceedsAndResetsFailureCount() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        WatchFaceSyncJobService.incrementConsecutiveFailures(ctx)
        assertEquals(1, WatchFaceSyncJobService.getConsecutiveFailures(ctx))

        val service = Robolectric.buildService(WatchFaceSyncJobService::class.java).create().get()
        var receivedForce: Boolean? = null
        val finishedResults = mutableListOf<Boolean>()
        service.syncRunner = { _, force -> receivedForce = force }
        service.jobFinishedCallback = { _, reschedule -> finishedResults.add(reschedule) }

        val started = service.onStartJob(newJobParams(forceUpdate = true))
        assertTrue(started)
        drainMainUntil { finishedResults.isNotEmpty() }

        assertEquals(true, receivedForce)
        assertEquals(listOf(false), finishedResults)
        assertEquals(0, WatchFaceSyncJobService.getConsecutiveFailures(ctx))
    }

    @Test
    fun watchFaceSyncJobService_retriesTransientFailuresUpToPersistedCap() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        WatchFaceSyncJobService.resetConsecutiveFailures(ctx)

        val rescheduleOutcomes = mutableListOf<Boolean>()
        // Create a fresh service instance on each attempt to verify persistence across process restarts.
        repeat(WatchFaceSyncJobService.MAX_RETRIES + 1) {
            val service = Robolectric.buildService(WatchFaceSyncJobService::class.java).create().get()
            var finished = false
            service.syncRunner = { _, _ -> throw IOException("transient failure") }
            service.jobFinishedCallback = { _, reschedule ->
                rescheduleOutcomes.add(reschedule)
                finished = true
            }
            assertTrue(service.onStartJob(newJobParams(forceUpdate = true)))
            drainMainUntil { finished }
        }

        // Attempts 1 and 2 request reschedule; attempt 3 hits MAX_RETRIES cap and stops.
        assertEquals(listOf(true, true, false), rescheduleOutcomes)
    }

    @Test
    fun watchFaceSyncJobService_doesNotRescheduleNonRetryableExceptions() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        WatchFaceSyncJobService.resetConsecutiveFailures(ctx)

        val nonRetryable = listOf(
            IllegalArgumentException("bad token"),
            IllegalStateException("no slots"),
            SecurityException("permission denied"),
        )
        for (exception in nonRetryable) {
            WatchFaceSyncJobService.resetConsecutiveFailures(ctx)
            val service = Robolectric.buildService(WatchFaceSyncJobService::class.java).create().get()
            val outcomes = mutableListOf<Boolean>()
            service.syncRunner = { _, _ -> throw exception }
            service.jobFinishedCallback = { _, reschedule -> outcomes.add(reschedule) }
            assertTrue(service.onStartJob(newJobParams(forceUpdate = true)))
            drainMainUntil { outcomes.isNotEmpty() }
            assertEquals(listOf(false), outcomes)
        }
    }

    @Test
    fun watchFaceSyncJobService_onStopJobCancelsWithoutCorruptingFailureCountOrFinishing() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        WatchFaceSyncJobService.resetConsecutiveFailures(ctx)

        val service = Robolectric.buildService(WatchFaceSyncJobService::class.java).create().get()
        val startedLatch = CompletableDeferred<Unit>()
        val releaseError = CompletableDeferred<Unit>()
        var jobFinishedCalled = false
        service.syncRunner = { _, _ ->
            startedLatch.complete(Unit)
            try {
                releaseError.await()
            } finally {
                // Simulate cancellation while sync work is unwinding.
            }
        }
        service.jobFinishedCallback = { _, _ -> jobFinishedCalled = true }

        val params = newJobParams(forceUpdate = true)
        assertTrue(service.onStartJob(params))
        drainMainUntil { startedLatch.isCompleted }

        val shouldReschedule = service.onStopJob(params)
        assertTrue(shouldReschedule)
        shadowOf(Looper.getMainLooper()).idle()

        assertFalse(jobFinishedCalled)
        assertEquals(0, WatchFaceSyncJobService.getConsecutiveFailures(ctx))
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
            val controller = createController(tempFile, installed, updatedTokens, supported = true)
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

            // Missing calendar date: non-forced is a no-op; forced falls back to GREEN.
            val missingDate = LocalDate.of(1999, 1, 1)
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = false,
                controller = controller,
                todayProvider = { missingDate },
            )
            assertEquals(listOf("token-purple", "token-purple"), updatedTokens)

            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = true,
                controller = controller,
                todayProvider = { missingDate },
            )
            assertEquals(listOf("token-purple", "token-purple", "token-green"), updatedTokens)

            // Unsupported device skips completely.
            val unsupportedController = createController(tempFile, installed, updatedTokens, supported = false)
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = true,
                controller = unsupportedController,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple", "token-purple", "token-green"), updatedTokens)

            // Locked in Direct Boot skips completely.
            shadowOf(userManager).setUserUnlocked(false)
            WatchFaceSyncJobService.executeSync(
                context = ctx,
                forceUpdate = true,
                controller = controller,
                todayProvider = { adventDate },
            )
            assertEquals(listOf("token-purple", "token-purple", "token-green"), updatedTokens)
        } finally {
            tempFile.delete()
        }
    }

    @Test
    fun watchFaceSyncJobService_executeSyncThrowsOnNonForcedSyncFailureForRetry() = runBlocking {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)

        val tempFile = File.createTempFile("sync_fail_test_", ".apk", ctx.cacheDir)
        try {
            val installed = WatchFacePushManager.WatchFaceDetails(
                slotId = "slot-1",
                versionCode = 1L,
                packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
                getMetaDataFunc = { key ->
                    if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
                },
            )
            val failingManager = object : WatchFacePushManager {
                override suspend fun listWatchFaces() =
                    WatchFacePushManager.ListWatchFacesResponse(listOf(installed), 0)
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
                    throw WatchFacePushManager.UpdateWatchFaceException(
                        WatchFacePushManager.UpdateWatchFaceException.ERROR_UNKNOWN,
                        RuntimeException("ipc timeout"),
                    )
                }
                override suspend fun isWatchFaceActive(watchfacePackageName: String) = true
                override suspend fun setWatchFaceAsActive(slotId: String) = Unit
            }
            val controller = WatchFacePushController(
                managerProvider = { failingManager },
                isSupportedCheck = { true },
                validationTokenProvider = { color -> "token-${WatchFacePushController.themeKeyForColor(color)}" },
                openApkFd = {
                    val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                    pfd to { runCatching { pfd.close() } }
                },
                bundledVersionCodeProvider = { 1L },
            )

            var caught: Throwable? = null
            try {
                WatchFaceSyncJobService.executeSync(
                    context = ctx,
                    forceUpdate = false,
                    controller = controller,
                    todayProvider = { LocalDate.of(2026, 11, 29) },
                )
            } catch (e: IOException) {
                caught = e
            }
            assertNotNull("Non-forced sync failure must throw IOException so JobScheduler retries", caught)
        } finally {
            tempFile.delete()
        }
    }

    @Test
    fun watchFaceSyncJobService_nonRetryableNonForcedFailureDoesNotReschedule() {
        val ctx = context()
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        WatchFaceSyncJobService.resetConsecutiveFailures(ctx)

        val tempFile = File.createTempFile("sync_nonretryable_test_", ".apk", ctx.cacheDir)
        try {
            val installed = WatchFacePushManager.WatchFaceDetails(
                slotId = "slot-1",
                versionCode = 1L,
                packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
                getMetaDataFunc = { key ->
                    if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
                },
            )
            val badTokenManager = object : WatchFacePushManager {
                override suspend fun listWatchFaces() =
                    WatchFacePushManager.ListWatchFacesResponse(listOf(installed), 0)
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
                    throw WatchFacePushManager.UpdateWatchFaceException(
                        WatchFacePushManager.UpdateWatchFaceException.ERROR_INVALID_VALIDATION_TOKEN,
                        RuntimeException("invalid token"),
                    )
                }
                override suspend fun isWatchFaceActive(watchfacePackageName: String) = true
                override suspend fun setWatchFaceAsActive(slotId: String) = Unit
            }
            val controller = WatchFacePushController(
                managerProvider = { badTokenManager },
                isSupportedCheck = { true },
                validationTokenProvider = { "token-purple" },
                openApkFd = {
                    val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                    pfd to { runCatching { pfd.close() } }
                },
                bundledVersionCodeProvider = { 1L },
            )

            val service = Robolectric.buildService(WatchFaceSyncJobService::class.java).create().get()
            val rescheduleOutcomes = mutableListOf<Boolean>()
            service.syncRunner = { serviceCtx, force ->
                WatchFaceSyncJobService.executeSync(
                    context = serviceCtx,
                    forceUpdate = force,
                    controller = controller,
                    todayProvider = { LocalDate.of(2026, 11, 29) },
                )
            }
            service.jobFinishedCallback = { _, reschedule -> rescheduleOutcomes.add(reschedule) }

            assertTrue(service.onStartJob(newJobParams(forceUpdate = false)))
            drainMainUntil { rescheduleOutcomes.isNotEmpty() }

            assertEquals(listOf(false), rescheduleOutcomes)
        } finally {
            tempFile.delete()
        }
    }

    @Test
    fun watchFaceSyncJobService_enqueueIfNeededTimesOutCleanlyAndReleasesMutex() = runBlocking {
        val ctx = context()
        val scheduler = ctx.getSystemService(JobScheduler::class.java)!!
        val userManager = ctx.getSystemService(UserManager::class.java)!!
        shadowOf(userManager).setUserUnlocked(true)
        scheduler.cancelAll()

        val tempFile = File.createTempFile("enqueue_timeout_", ".apk", ctx.cacheDir)
        try {
            val hungManager = object : WatchFacePushManager {
                override suspend fun listWatchFaces(): WatchFacePushManager.ListWatchFacesResponse {
                    CompletableDeferred<Unit>().await()
                    error("unreachable")
                }
                override suspend fun removeWatchFace(slotId: String) = Unit
                override suspend fun addWatchFace(
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails = error("unexpected")
                override suspend fun updateWatchFace(
                    slotId: String,
                    apkFd: ParcelFileDescriptor,
                    validationToken: String,
                ): WatchFacePushManager.WatchFaceDetails = error("unexpected")
                override suspend fun isWatchFaceActive(watchfacePackageName: String) = false
                override suspend fun setWatchFaceAsActive(slotId: String) = Unit
            }
            val hungController = WatchFacePushController(
                managerProvider = { hungManager },
                isSupportedCheck = { true },
                validationTokenProvider = { "token-purple" },
                openApkFd = {
                    val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                    pfd to { runCatching { pfd.close() } }
                },
                queryTimeoutMs = 10_000L,
            )

            // Outer withTimeoutOrNull cancels hung needsSync cleanly without scheduling or leaking syncMutex.
            WatchFaceSyncJobService.enqueueIfNeeded(
                context = ctx,
                color = LiturgicalColor.PURPLE,
                timeoutMs = 50L,
            ) { hungController }
            assertNull(scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID))

            // Verify syncMutex was released so a healthy call succeeds immediately.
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
            val healthyController = createController(tempFile, installed, mutableListOf(), supported = true)
            WatchFaceSyncJobService.enqueueIfNeeded(
                context = ctx,
                color = LiturgicalColor.PURPLE,
            ) { healthyController }
            assertNotNull(scheduler.getPendingJob(WatchFaceSyncJobService.JOB_ID))
        } finally {
            tempFile.delete()
        }
    }

    private fun createController(
        tempFile: File,
        installed: MutableList<WatchFacePushManager.WatchFaceDetails>,
        updatedTokens: MutableList<String>,
        supported: Boolean,
    ): WatchFacePushController {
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
        return WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { supported },
            validationTokenProvider = { color -> "token-${WatchFacePushController.themeKeyForColor(color)}" },
            openApkFd = {
                val pfd = ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY)
                pfd to { runCatching { pfd.close() } }
            },
            bundledVersionCodeProvider = { 1L },
        )
    }
}
