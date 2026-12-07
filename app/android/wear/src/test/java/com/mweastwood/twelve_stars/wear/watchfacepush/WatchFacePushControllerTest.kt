package com.mweastwood.twelve_stars.wear.watchfacepush

import android.os.ParcelFileDescriptor
import androidx.wear.watchfacepush.WatchFacePushManager
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.File
import java.util.concurrent.atomic.AtomicInteger

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WatchFacePushControllerTest {
    private class FakeWatchFacePushManager(
        var installed: MutableList<WatchFacePushManager.WatchFaceDetails> = mutableListOf(),
        var remainingSlots: Int = 1,
        var activePackageName: String? = null,
        var failAdd: Boolean = false,
        var failUpdate: Boolean = false,
        var failSetActiveWithSecurityException: Boolean = false,
        var listDelayMs: Long = 0L,
        var activeDelayMs: Long = 0L,
        var addDelayMs: Long = 0L,
        var updateDelayMs: Long = 0L,
        var setActiveDelayMs: Long = 0L,
        var hangList: Boolean = false,
        var hangActive: Boolean = false,
        var hangAdd: Boolean = false,
        var hangUpdate: Boolean = false,
        var hangSetActive: Boolean = false,
        var failListException: Exception? = null,
        var failActiveException: Exception? = null,
        var failAddException: Exception? = null,
        var failUpdateException: Exception? = null,
        var failSetActiveException: Exception? = null,
        var onUpdateStarted: CompletableDeferred<Unit>? = null,
        var releaseUpdate: CompletableDeferred<Unit>? = null,
        var nextVersionCode: Long = 2L,
    ) : WatchFacePushManager {
        var addCalls = 0
        var updateCalls = 0
        var setActiveCalls = 0
        var lastToken: String? = null
        var lastUpdatedSlotId: String? = null
        val callLog = mutableListOf<String>()
        private val inFlightUpdates = AtomicInteger(0)
        var maxConcurrentUpdates = 0

        private fun metadataForToken(validationToken: String): (String) -> List<String> {
            val theme = validationToken.removePrefix("token-").takeIf { it != validationToken }
            return { key ->
                if (theme != null && key == WatchFacePushController.META_LITURGICAL_THEME) {
                    listOf(theme)
                } else {
                    emptyList()
                }
            }
        }

        override suspend fun listWatchFaces(): WatchFacePushManager.ListWatchFacesResponse {
            if (hangList) CompletableDeferred<Unit>().await()
            if (listDelayMs > 0L) delay(listDelayMs)
            callLog.add("listWatchFaces")
            failListException?.let { throw it }
            return WatchFacePushManager.ListWatchFacesResponse(installed.toList(), remainingSlots)
        }

        override suspend fun removeWatchFace(slotId: String) {
            callLog.add("removeWatchFace")
            installed.removeAll { it.slotId == slotId }
            remainingSlots++
        }

        override suspend fun addWatchFace(
            apkFd: ParcelFileDescriptor,
            validationToken: String,
        ): WatchFacePushManager.WatchFaceDetails {
            if (hangAdd) CompletableDeferred<Unit>().await()
            if (addDelayMs > 0L) delay(addDelayMs)
            callLog.add("addWatchFace")
            addCalls++
            lastToken = validationToken
            failAddException?.let { throw it }
            if (failAdd) throw IllegalStateException("Simulated add failure")
            val details = WatchFacePushManager.WatchFaceDetails(
                slotId = "slot-1",
                versionCode = nextVersionCode,
                packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
                getMetaDataFunc = metadataForToken(validationToken),
            )
            installed.add(details)
            remainingSlots = (remainingSlots - 1).coerceAtLeast(0)
            return details
        }

        override suspend fun updateWatchFace(
            slotId: String,
            apkFd: ParcelFileDescriptor,
            validationToken: String,
        ): WatchFacePushManager.WatchFaceDetails {
            val current = inFlightUpdates.incrementAndGet()
            synchronized(this) {
                if (current > maxConcurrentUpdates) maxConcurrentUpdates = current
            }
            try {
                onUpdateStarted?.complete(Unit)
                if (hangUpdate) CompletableDeferred<Unit>().await()
                releaseUpdate?.await()
                if (updateDelayMs > 0L) delay(updateDelayMs)
                callLog.add("updateWatchFace")
                updateCalls++
                lastToken = validationToken
                lastUpdatedSlotId = slotId
                failUpdateException?.let { throw it }
                if (failUpdate) throw IllegalStateException("Simulated update failure")
                val updated = WatchFacePushManager.WatchFaceDetails(
                    slotId = slotId,
                    versionCode = nextVersionCode,
                    packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
                    getMetaDataFunc = metadataForToken(validationToken),
                )
                installed.removeAll { it.slotId == slotId }
                installed.add(updated)
                return updated
            } finally {
                inFlightUpdates.decrementAndGet()
            }
        }

        override suspend fun isWatchFaceActive(watchfacePackageName: String): Boolean {
            if (hangActive) CompletableDeferred<Unit>().await()
            if (activeDelayMs > 0L) delay(activeDelayMs)
            callLog.add("isWatchFaceActive")
            failActiveException?.let { throw it }
            return activePackageName == watchfacePackageName
        }

        override suspend fun setWatchFaceAsActive(slotId: String) {
            if (hangSetActive) CompletableDeferred<Unit>().await()
            if (setActiveDelayMs > 0L) delay(setActiveDelayMs)
            callLog.add("setWatchFaceAsActive")
            setActiveCalls++
            failSetActiveException?.let { throw it }
            if (failSetActiveWithSecurityException) {
                throw SecurityException("Missing SET_PUSHED_WATCH_FACE_AS_ACTIVE")
            }
            activePackageName = installed.firstOrNull { it.slotId == slotId }?.packageName
        }
    }

    private fun openTempFd(onCleanup: () -> Unit): Pair<ParcelFileDescriptor, () -> Unit> {
        val temp = File.createTempFile("wf_test_", ".apk")
        temp.writeBytes(byteArrayOf(1, 2, 3))
        val pfd = ParcelFileDescriptor.open(temp, ParcelFileDescriptor.MODE_READ_ONLY)
        return pfd to {
            runCatching { pfd.close() }
            temp.delete()
            onCleanup()
        }
    }

    @Test
    fun installAndActivate_addsNewWatchFaceWithRequestedColorAndActivates() = runBlocking {
        val manager = FakeWatchFacePushManager()
        var cleanedUp = false
        var openedColor: LiturgicalColor? = null
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { color ->
                openedColor = color
                openTempFd { cleanedUp = true }
            },
        )

        val outcome = controller.installAndActivate(
            canSetActive = true,
            color = LiturgicalColor.PURPLE,
        )

        assertEquals(WatchFacePushOutcome.Activated, outcome)
        assertEquals(LiturgicalColor.PURPLE, openedColor)
        assertEquals(1, manager.addCalls)
        assertEquals(0, manager.updateCalls)
        assertEquals(1, manager.setActiveCalls)
        assertEquals("token-purple", manager.lastToken)
        assertTrue(cleanedUp)
        assertTrue(controller.isBundledWatchFaceActive())
    }

    @Test
    fun installAndActivate_updatesExistingSlotChecksActiveBeforeUpdateAndListsOnce() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val existing = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-existing",
            versionCode = 1L,
            packageName = pkg,
            getMetaDataFunc = { emptyList() },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existing),
            remainingSlots = 0,
            activePackageName = pkg,
        )
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )

        val outcome = controller.installAndActivate(canSetActive = true)

        assertEquals(WatchFacePushOutcome.AlreadyActive, outcome)
        assertEquals(0, manager.addCalls)
        assertEquals(1, manager.updateCalls)
        assertEquals("slot-existing", manager.lastUpdatedSlotId)
        assertEquals(0, manager.setActiveCalls)
        assertEquals(1, manager.callLog.count { it == "listWatchFaces" })
        val activeCheckIdx = manager.callLog.indexOf("isWatchFaceActive")
        val updateIdx = manager.callLog.indexOf("updateWatchFace")
        assertTrue(
            "isWatchFaceActive must be checked before updateWatchFace, log=${manager.callLog}",
            activeCheckIdx in 0 until updateIdx,
        )
        assertEquals(
            "isWatchFaceActive must not be called again right after updateWatchFace",
            activeCheckIdx,
            manager.callLog.lastIndexOf("isWatchFaceActive"),
        )
    }

    @Test
    fun syncColorIfInstalled_updatesOnMismatchThenSkipsSubsequentMatchingCall() = runBlocking {
        val existing = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
            },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existing),
            remainingSlots = 0,
            nextVersionCode = 2L,
        )
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
        )

        assertTrue(controller.needsSync(LiturgicalColor.PURPLE))
        assertTrue(controller.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(1, manager.updateCalls)
        assertEquals("token-purple", manager.lastToken)

        // After the update, metadata now matches PURPLE so subsequent checks no-op.
        assertFalse(controller.needsSync(LiturgicalColor.PURPLE))
        assertFalse(controller.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(1, manager.updateCalls)
    }

    @Test
    fun syncColorIfInstalled_updatesWhenMetadataMissingOrThrows() = runBlocking {
        val missingMeta = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { emptyList() },
        )
        val managerMissing = FakeWatchFacePushManager(
            installed = mutableListOf(missingMeta),
            remainingSlots = 0,
        )
        val controllerMissing = WatchFacePushController(
            managerProvider = { managerMissing },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
        )
        assertTrue(controllerMissing.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(1, managerMissing.updateCalls)

        val throwingMeta = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-2",
            versionCode = 2L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { throw IllegalStateException("metadata read failed") },
        )
        val managerThrowing = FakeWatchFacePushManager(
            installed = mutableListOf(throwingMeta),
            remainingSlots = 0,
        )
        val controllerThrowing = WatchFacePushController(
            managerProvider = { managerThrowing },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
        )
        assertTrue(controllerThrowing.syncColorIfInstalled(LiturgicalColor.RED))
        assertEquals(1, managerThrowing.updateCalls)
    }

    @Test
    fun syncColorIfInstalled_normalizesWhitespaceCaseAndHonorsForce() = runBlocking {
        val existing = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf(" PURPLE ") else emptyList()
            },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existing),
            remainingSlots = 0,
        )
        var openCalls = 0
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = {
                openCalls++
                openTempFd {}
            },
            bundledVersionCodeProvider = { 2L },
        )

        assertFalse(controller.needsSync(LiturgicalColor.PURPLE))
        assertFalse(controller.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(0, manager.updateCalls)
        assertEquals(0, openCalls)

        assertTrue(controller.syncColorIfInstalled(LiturgicalColor.PURPLE, force = true))
        assertEquals(1, manager.updateCalls)
        assertEquals(1, openCalls)
    }

    @Test
    fun syncColorIfInstalled_updatesWhenBundledVersionCodeIsNewerEvenWithMatchingTheme() = runBlocking {
        val existing = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 101032000L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("purple") else emptyList()
            },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existing),
            remainingSlots = 0,
            nextVersionCode = 101032100L,
        )
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 101032100L },
        )

        assertTrue(controller.needsSync(LiturgicalColor.PURPLE))
        assertTrue(controller.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(1, manager.updateCalls)
        assertFalse(controller.needsSync(LiturgicalColor.PURPLE))
    }

    @Test
    fun syncColorIfInstalled_handlesNoInstalledUnsupportedBlankTokenAndUpdateErrorWithCleanup() = runBlocking {
        var openCalls = 0
        val emptyManager = FakeWatchFacePushManager()
        val controllerEmpty = WatchFacePushController(
            managerProvider = { emptyManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = {
                openCalls++
                openTempFd {}
            },
        )
        assertFalse(controllerEmpty.needsSync(LiturgicalColor.PURPLE))
        assertFalse(controllerEmpty.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(0, openCalls)

        val installedSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 1L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { emptyList() },
        )
        val managerUnsupported = FakeWatchFacePushManager(installed = mutableListOf(installedSlot))
        val controllerUnsupported = WatchFacePushController(
            managerProvider = { managerUnsupported },
            isSupportedCheck = { false },
            validationTokenProvider = { "token-purple" },
            openApkFd = {
                openCalls++
                openTempFd {}
            },
        )
        assertFalse(controllerUnsupported.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(0, openCalls)

        val managerBlankToken = FakeWatchFacePushManager(installed = mutableListOf(installedSlot))
        val controllerBlankToken = WatchFacePushController(
            managerProvider = { managerBlankToken },
            isSupportedCheck = { true },
            validationTokenProvider = { "   " },
            openApkFd = {
                openCalls++
                openTempFd {}
            },
        )
        assertFalse(controllerBlankToken.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertEquals(0, openCalls)

        var cleanedUp = false
        val managerFailing = FakeWatchFacePushManager(
            installed = mutableListOf(installedSlot),
            failUpdate = true,
        )
        val controllerFailing = WatchFacePushController(
            managerProvider = { managerFailing },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd { cleanedUp = true } },
        )
        assertFalse(controllerFailing.syncColorIfInstalled(LiturgicalColor.PURPLE))
        assertTrue("Temp APK FD must be cleaned up when updateWatchFace throws", cleanedUp)
    }

    @Test
    fun syncColorIfInstalled_serializesConcurrentCallsAndCoalescesDuplicateUpdate() = runBlocking {
        val existing = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars",
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
            },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existing),
            remainingSlots = 0,
            updateDelayMs = 60L,
            nextVersionCode = 2L,
        )
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
        )

        val first = async { controller.syncColorIfInstalled(LiturgicalColor.PURPLE) }
        val second = async { controller.syncColorIfInstalled(LiturgicalColor.PURPLE) }
        val results = listOf(first.await(), second.await())

        assertEquals(1, manager.maxConcurrentUpdates)
        assertEquals(1, manager.updateCalls)
        assertEquals(1, results.count { it })
        assertEquals(1, results.count { !it })
    }

    @Test
    fun sweepStaleTempApks_deletesOnlyWatchFaceTempFiles() {
        val dir = java.nio.file.Files.createTempDirectory("wf_cache_test_").toFile()
        try {
            val stale1 = File(dir, "twelve_stars_wf_123.apk").apply { writeText("a") }
            val stale2 = File(dir, "twelve_stars_wf_456.apk").apply { writeText("b") }
            val unrelated = File(dir, "other_cache.tmp").apply { writeText("c") }

            WatchFacePushController.sweepStaleTempApks(dir)

            assertFalse(stale1.exists())
            assertFalse(stale2.exists())
            assertTrue(unrelated.exists())
        } finally {
            dir.deleteRecursively()
        }
    }

    @Test
    fun themeKeyAndAssetName_mapAllLiturgicalColors() {
        assertEquals("watchface_green.apk", WatchFacePushController.assetNameForColor(LiturgicalColor.GREEN))
        assertEquals("watchface_purple.apk", WatchFacePushController.assetNameForColor(LiturgicalColor.PURPLE))
        assertEquals("watchface_rose.apk", WatchFacePushController.assetNameForColor(LiturgicalColor.ROSE))
        assertEquals("watchface_red.apk", WatchFacePushController.assetNameForColor(LiturgicalColor.RED))
        assertEquals("watchface_white.apk", WatchFacePushController.assetNameForColor(LiturgicalColor.WHITE))
    }

    @Test
    fun installAndActivate_installsToGalleryWhenPermissionNotGranted() = runBlocking {
        val manager = FakeWatchFacePushManager()
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-1" },
            openApkFd = { openTempFd {} },
        )

        val outcome = controller.installAndActivate(canSetActive = false)

        assertTrue(outcome is WatchFacePushOutcome.InstalledPickInGallery)
        assertEquals(1, manager.addCalls)
        assertEquals(0, manager.setActiveCalls)
    }

    @Test
    fun installAndActivate_fallsBackToGalleryOnSecurityException() = runBlocking {
        val manager = FakeWatchFacePushManager(failSetActiveWithSecurityException = true)
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-1" },
            openApkFd = { openTempFd {} },
        )

        val outcome = controller.installAndActivate(canSetActive = true)

        assertTrue(outcome is WatchFacePushOutcome.InstalledPickInGallery)
        assertEquals(1, manager.addCalls)
        assertEquals(1, manager.setActiveCalls)
    }

    @Test
    fun installAndActivate_failsWhenNoSlotsAvailable() = runBlocking {
        val manager = FakeWatchFacePushManager(remainingSlots = 0)
        var cleanedUp = false
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-1" },
            openApkFd = { openTempFd { cleanedUp = true } },
        )

        val outcome = controller.installAndActivate(canSetActive = true)

        assertTrue(outcome is WatchFacePushOutcome.Failed)
        assertTrue(cleanedUp)
        assertEquals(0, manager.addCalls)
    }

    @Test
    fun installAndActivate_failsWhenValidationTokenIsBlank() = runBlocking {
        val manager = FakeWatchFacePushManager()
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "   " },
            openApkFd = { openTempFd {} },
        )

        val outcome = controller.installAndActivate(canSetActive = true)

        assertTrue(outcome is WatchFacePushOutcome.Failed)
        assertEquals(0, manager.addCalls)
    }

    @Test
    fun installAndActivate_returnsFailedAndCleansUpWhenAddThrows() = runBlocking {
        val manager = FakeWatchFacePushManager(failAdd = true)
        var cleanedUp = false
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-1" },
            openApkFd = { openTempFd { cleanedUp = true } },
        )

        val outcome = controller.installAndActivate(canSetActive = true)

        assertTrue(outcome is WatchFacePushOutcome.Failed)
        assertTrue(cleanedUp)
    }

    @Test
    fun isSupportedFalse_returnsFailedAndNotActive() = runBlocking {
        val manager = FakeWatchFacePushManager()
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { false },
            validationTokenProvider = { "token-1" },
            openApkFd = { openTempFd {} },
        )

        assertFalse(controller.isBundledWatchFaceActive())
        assertTrue(controller.installAndActivate(canSetActive = true) is WatchFacePushOutcome.Failed)
        assertEquals(0, manager.addCalls)
    }

    @Test
    fun inspectStatus_reportsInstalledActiveSyncStateAndHandlesActiveCheckError() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val emptyController = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager() },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )
        assertEquals(
            WatchFaceStatus(isInstalled = false, isActive = false, needsSync = false),
            emptyController.inspectStatus(LiturgicalColor.PURPLE),
        )

        val greenSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = pkg,
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
            },
        )
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(greenSlot),
            remainingSlots = 0,
            activePackageName = pkg,
        )
        val controller = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
        )
        assertEquals(
            WatchFaceStatus(
                isInstalled = true,
                isActive = true,
                needsSync = true,
                installedTheme = "green",
                errorDetail = null,
            ),
            controller.inspectStatus(LiturgicalColor.PURPLE),
        )
        assertEquals(
            WatchFaceStatus(
                isInstalled = true,
                isActive = true,
                needsSync = false,
                installedTheme = "green",
                errorDetail = null,
            ),
            controller.inspectStatus(LiturgicalColor.GREEN),
        )

        // IsWatchFaceActiveException is non-fatal so status still reports installed + needsSync.
        manager.failActiveException = WatchFacePushManager.IsWatchFaceActiveException(
            WatchFacePushManager.IsWatchFaceActiveException.ERROR_UNKNOWN,
            RuntimeException("ipc error"),
        )
        assertEquals(
            WatchFaceStatus(
                isInstalled = true,
                isActive = false,
                needsSync = true,
                installedTheme = "green",
                errorDetail = null,
            ),
            controller.inspectStatus(LiturgicalColor.PURPLE),
        )
    }

    @Test
    fun inspectStatus_surfacesListErrorAndStepTimeouts() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val listErrorManager = FakeWatchFacePushManager(
            failListException = WatchFacePushManager.ListWatchFacesException(
                WatchFacePushManager.ListWatchFacesException.ERROR_UNKNOWN,
                RuntimeException("list failed"),
            ),
        )
        val listErrorController = WatchFacePushController(
            managerProvider = { listErrorManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )
        val listErrorStatus = listErrorController.inspectStatus(LiturgicalColor.PURPLE)
        assertFalse(listErrorStatus.isInstalled)
        assertEquals(
            "List error ${WatchFacePushManager.ListWatchFacesException.ERROR_UNKNOWN}",
            listErrorStatus.errorDetail,
        )

        val slowListManager = FakeWatchFacePushManager(hangList = true)
        val slowListController = WatchFacePushController(
            managerProvider = { slowListManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            queryTimeoutMs = 40L,
        )
        assertEquals("Timed out: list", slowListController.inspectStatus(LiturgicalColor.PURPLE).errorDetail)

        val hungActiveManager = FakeWatchFacePushManager(
            installed = mutableListOf(
                WatchFacePushManager.WatchFaceDetails(
                    slotId = "slot-1",
                    versionCode = 2L,
                    packageName = pkg,
                    getMetaDataFunc = { key ->
                        if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
                    },
                ),
            ),
            hangActive = true,
        )
        val hungActiveController = WatchFacePushController(
            managerProvider = { hungActiveManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            bundledVersionCodeProvider = { 2L },
            queryTimeoutMs = 40L,
        )
        // When sync is needed, active-check timeout must preserve isInstalled + needsSync so auto-sync still runs.
        assertEquals(
            WatchFaceStatus(
                isInstalled = true,
                isActive = false,
                needsSync = true,
                installedTheme = "green",
                errorDetail = null,
            ),
            hungActiveController.inspectStatus(LiturgicalColor.PURPLE),
        )
        // When already up-to-date, active-check timeout is surfaced in errorDetail.
        assertEquals(
            WatchFaceStatus(
                isInstalled = true,
                isActive = false,
                needsSync = false,
                installedTheme = "green",
                errorDetail = "Timed out: active",
            ),
            hungActiveController.inspectStatus(LiturgicalColor.GREEN),
        )
    }

    @Test
    fun syncColorIfInstalledDetailed_reportsAllOutcomesAndReleasesLockOnTimeout() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val emptyController = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager() },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )
        assertEquals(
            WatchFaceSyncOutcome.NotInstalled,
            emptyController.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE),
        )

        val greenSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = pkg,
            getMetaDataFunc = { key ->
                if (key == WatchFacePushController.META_LITURGICAL_THEME) listOf("green") else emptyList()
            },
        )
        var cleanedUp = false
        val slowUpdateManager = FakeWatchFacePushManager(
            installed = mutableListOf(greenSlot),
            remainingSlots = 0,
            hangUpdate = true,
        )
        val controller = WatchFacePushController(
            managerProvider = { slowUpdateManager },
            isSupportedCheck = { true },
            validationTokenProvider = { color -> "token-${color.name.lowercase()}" },
            openApkFd = { openTempFd { cleanedUp = true } },
            bundledVersionCodeProvider = { 2L },
            pushTimeoutMs = 50L,
        )

        assertEquals(
            WatchFaceSyncOutcome.Failed("Timed out: update", retryable = true),
            controller.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE),
        )
        assertTrue("Temp APK FD must be cleaned up on timeout", cleanedUp)

        // Mutex must have been released after the timeout so a subsequent call succeeds immediately.
        slowUpdateManager.hangUpdate = false
        assertEquals(
            WatchFaceSyncOutcome.Updated,
            controller.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE),
        )
        assertEquals(
            WatchFaceSyncOutcome.UpToDate,
            controller.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE),
        )

        // Deterministic token/APK errors are non-retryable.
        slowUpdateManager.failUpdateException = WatchFacePushManager.UpdateWatchFaceException(
            WatchFacePushManager.UpdateWatchFaceException.ERROR_INVALID_VALIDATION_TOKEN,
            RuntimeException("bad token"),
        )
        assertEquals(
            WatchFaceSyncOutcome.Failed(
                reason = "Update error ${WatchFacePushManager.UpdateWatchFaceException.ERROR_INVALID_VALIDATION_TOKEN}",
                retryable = false,
            ),
            controller.syncColorIfInstalledDetailed(LiturgicalColor.RED, force = true),
        )

        // Unknown update errors remain retryable.
        slowUpdateManager.failUpdateException = WatchFacePushManager.UpdateWatchFaceException(
            WatchFacePushManager.UpdateWatchFaceException.ERROR_UNKNOWN,
            RuntimeException("transient"),
        )
        assertEquals(
            WatchFaceSyncOutcome.Failed(
                reason = "Update error ${WatchFacePushManager.UpdateWatchFaceException.ERROR_UNKNOWN}",
                retryable = true,
            ),
            controller.syncColorIfInstalledDetailed(LiturgicalColor.RED, force = true),
        )

        // Blank validation token is non-retryable.
        val blankTokenController = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager(installed = mutableListOf(greenSlot), remainingSlots = 0) },
            isSupportedCheck = { true },
            validationTokenProvider = { "  " },
            openApkFd = { openTempFd {} },
        )
        assertEquals(
            WatchFaceSyncOutcome.Failed("Missing validation token", retryable = false),
            blankTokenController.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE),
        )
    }

    @Test
    fun installAndActivate_timesOutEachHungStepAndReleasesLock() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val existingSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 2L,
            packageName = pkg,
            getMetaDataFunc = { emptyList() },
        )

        // 1. Hung listWatchFaces
        val hungList = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager(hangList = true) },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            queryTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.Failed("Timed out: list"),
            hungList.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )

        // 2. Hung updateWatchFace
        var cleanedUpUpdate = false
        val hungUpdateManager = FakeWatchFacePushManager(
            installed = mutableListOf(existingSlot),
            remainingSlots = 0,
            hangUpdate = true,
        )
        val hungUpdate = WatchFacePushController(
            managerProvider = { hungUpdateManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd { cleanedUpUpdate = true } },
            pushTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.Failed("Timed out: update"),
            hungUpdate.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
        assertTrue(cleanedUpUpdate)

        // 3. Hung addWatchFace
        var cleanedUpAdd = false
        val hungAdd = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager(hangAdd = true) },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd { cleanedUpAdd = true } },
            pushTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.Failed("Timed out: add"),
            hungAdd.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
        assertTrue(cleanedUpAdd)

        // 4. Hung setWatchFaceAsActive after successful install -> InstalledPickInGallery (already in picker)
        val hungActivate = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager(hangSetActive = true) },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            queryTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.InstalledPickInGallery("Timed out: activate"),
            hungActivate.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )

        // 5. Hung pre-update isWatchFaceActive falls back to false so update + activation still succeed.
        val hungPreActiveManager = FakeWatchFacePushManager(
            installed = mutableListOf(existingSlot),
            remainingSlots = 0,
            hangActive = true,
        )
        val hungPreActive = WatchFacePushController(
            managerProvider = { hungPreActiveManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            queryTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.Activated,
            hungPreActive.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
        assertEquals(1, hungPreActiveManager.updateCalls)
        assertEquals(1, hungPreActiveManager.setActiveCalls)

        // 6. Hung post-add isWatchFaceActive falls back to false so activation still succeeds.
        val hungPostActiveManager = FakeWatchFacePushManager(hangActive = true)
        val hungPostActive = WatchFacePushController(
            managerProvider = { hungPostActiveManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            queryTimeoutMs = 40L,
        )
        assertEquals(
            WatchFacePushOutcome.Activated,
            hungPostActive.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
        assertEquals(1, hungPostActiveManager.addCalls)
        assertEquals(1, hungPostActiveManager.setActiveCalls)

        // 7. After all timeouts, syncMutex is unlocked so a healthy call succeeds immediately.
        val healthy = WatchFacePushController(
            managerProvider = { FakeWatchFacePushManager() },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )
        assertEquals(
            WatchFacePushOutcome.Activated,
            healthy.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
    }

    @Test
    fun installAndActivate_lockContentionTimesOutWithActiveStepAndDoesNotBreakHolder() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val existingSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 1L,
            packageName = pkg,
            getMetaDataFunc = { emptyList() },
        )
        val updateStarted = CompletableDeferred<Unit>()
        val releaseUpdate = CompletableDeferred<Unit>()
        val manager = FakeWatchFacePushManager(
            installed = mutableListOf(existingSlot),
            remainingSlots = 0,
            onUpdateStarted = updateStarted,
            releaseUpdate = releaseUpdate,
        )
        val holderController = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            pushTimeoutMs = 5_000L,
            lockTimeoutMs = 5_000L,
        )
        val waiterController = WatchFacePushController(
            managerProvider = { manager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            lockTimeoutMs = 50L,
        )

        val holderDeferred = async {
            holderController.syncColorIfInstalledDetailed(LiturgicalColor.PURPLE, force = true)
        }
        updateStarted.await()

        val waiterOutcome = waiterController.installAndActivate(
            canSetActive = true,
            color = LiturgicalColor.PURPLE,
        )
        assertEquals(WatchFacePushOutcome.Failed("Timed out: busy (update)"), waiterOutcome)

        releaseUpdate.complete(Unit)
        assertEquals(WatchFaceSyncOutcome.Updated, holderDeferred.await())
        assertNull(holderController.inspectStatus(LiturgicalColor.PURPLE).errorDetail)
    }

    @Test
    fun installAndActivate_preservesParentCancellationAndIgnoresPreUpdateActiveError() = runBlocking {
        val pkg = "com.mweastwood.twelve_stars.watchfacepush.twelve_stars"
        val existingSlot = WatchFacePushManager.WatchFaceDetails(
            slotId = "slot-1",
            versionCode = 1L,
            packageName = pkg,
            getMetaDataFunc = { emptyList() },
        )

        // Pre-update IsWatchFaceActiveException should not abort update + activation.
        val activeErrorManager = FakeWatchFacePushManager(
            installed = mutableListOf(existingSlot),
            remainingSlots = 0,
            failActiveException = WatchFacePushManager.IsWatchFaceActiveException(
                WatchFacePushManager.IsWatchFaceActiveException.ERROR_UNKNOWN,
                RuntimeException("active check failed"),
            ),
        )
        val activeErrorController = WatchFacePushController(
            managerProvider = { activeErrorManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
        )
        assertEquals(
            WatchFacePushOutcome.Activated,
            activeErrorController.installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
        assertEquals(1, activeErrorManager.updateCalls)
        assertEquals(1, activeErrorManager.setActiveCalls)

        // Parent coroutine cancellation must propagate CancellationException (not return Failed) and release mutex.
        val started = CompletableDeferred<Unit>()
        val neverFinish = CompletableDeferred<Unit>()
        val cancellingManager = FakeWatchFacePushManager(
            installed = mutableListOf(existingSlot),
            remainingSlots = 0,
            onUpdateStarted = started,
            releaseUpdate = neverFinish,
        )
        val cancellingController = WatchFacePushController(
            managerProvider = { cancellingManager },
            isSupportedCheck = { true },
            validationTokenProvider = { "token-purple" },
            openApkFd = { openTempFd {} },
            pushTimeoutMs = 10_000L,
        )
        var outcomeReturned: WatchFacePushOutcome? = null
        var caughtCancellation = false
        val job = launch {
            try {
                outcomeReturned = cancellingController.installAndActivate(
                    canSetActive = true,
                    color = LiturgicalColor.PURPLE,
                )
            } catch (e: CancellationException) {
                caughtCancellation = true
                throw e
            }
        }
        started.await()
        job.cancel()
        job.join()

        assertTrue("Parent cancellation must propagate CancellationException", caughtCancellation)
        assertNull("Cancelled installAndActivate must not return a Failed outcome", outcomeReturned)

        // Mutex must be released after cancellation.
        assertEquals(
            WatchFacePushOutcome.Activated,
            WatchFacePushController(
                managerProvider = { FakeWatchFacePushManager() },
                isSupportedCheck = { true },
                validationTokenProvider = { "token-purple" },
                openApkFd = { openTempFd {} },
            ).installAndActivate(canSetActive = true, color = LiturgicalColor.PURPLE),
        )
    }
}
