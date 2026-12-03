package com.mweastwood.twelve_stars.wear.watchfacepush

import android.os.ParcelFileDescriptor
import androidx.wear.watchfacepush.WatchFacePushManager
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import kotlinx.coroutines.async
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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
        var updateDelayMs: Long = 0L,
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
            callLog.add("listWatchFaces")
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
            callLog.add("addWatchFace")
            addCalls++
            lastToken = validationToken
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
                if (updateDelayMs > 0L) delay(updateDelayMs)
                callLog.add("updateWatchFace")
                updateCalls++
                lastToken = validationToken
                lastUpdatedSlotId = slotId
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
            callLog.add("isWatchFaceActive")
            return activePackageName == watchfacePackageName
        }

        override suspend fun setWatchFaceAsActive(slotId: String) {
            callLog.add("setWatchFaceAsActive")
            setActiveCalls++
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
}
