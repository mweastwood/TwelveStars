package com.mweastwood.twelve_stars.wear.watchfacepush

import android.content.Context
import android.os.UserManager
import android.util.Log
import androidx.work.Configuration
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import androidx.work.workDataOf
import com.mweastwood.twelve_stars.wear.R
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import com.mweastwood.twelve_stars.wear.data.LiturgicalRepository
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.withTimeoutOrNull
import java.time.LocalDate

/**
 * Background worker that pushes the matching liturgical-color Watch Face Format APK via
 * Watch Face Push outside BroadcastReceiver ANR windows and with process-lifetime guarantees.
 */
class WatchFaceSyncWorker(
    appContext: Context,
    workerParams: WorkerParameters,
) : CoroutineWorker(appContext, workerParams) {

    override suspend fun doWork(): Result {
        val userManager = applicationContext.getSystemService(UserManager::class.java)
        if (userManager != null && !userManager.isUserUnlocked) {
            return Result.success()
        }

        val controller = WatchFacePushController(applicationContext)
        if (!controller.isSupported()) {
            return Result.success()
        }

        val forceUpdate = inputData.getBoolean(KEY_FORCE_UPDATE, false)
        val dayInfo = runCatching {
            applicationContext.resources.openRawResource(R.raw.liturgical_calendar).use { stream ->
                LiturgicalRepository.loadFromStream(stream).dayForDate(LocalDate.now())
            }
        }.getOrNull()

        return try {
            if (forceUpdate) {
                controller.installOrUpdateWatchFace(dayInfo?.color ?: LiturgicalColor.GREEN)
            } else if (dayInfo != null) {
                controller.syncColorIfInstalled(dayInfo.color)
            }
            Result.success()
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Watch face sync worker failed (attempt=$runAttemptCount, force=$forceUpdate)", e)
            if (runAttemptCount < MAX_RETRIES) Result.retry() else Result.failure()
        }
    }

    companion object {
        private const val TAG = "WatchFaceSyncWorker"
        const val UNIQUE_WORK_NAME = "twelve_stars_watchface_sync"
        const val KEY_FORCE_UPDATE = "force_update"
        private const val MAX_RETRIES = 2
        private const val NEEDS_SYNC_TIMEOUT_MS = 1_500L

        fun enqueue(context: Context, forceUpdate: Boolean) {
            val appContext = context.applicationContext
            val userManager = appContext.getSystemService(UserManager::class.java)
            if (userManager != null && !userManager.isUserUnlocked) return

            // Complication services are directBootAware="true", so after reboot the process may
            // start before unlock when InitializationProvider (directBootAware="false") is skipped.
            // Lazily initialize WorkManager once unlocked if it has not been initialized yet.
            if (!WorkManager.isInitialized()) {
                runCatching {
                    WorkManager.initialize(appContext, Configuration.Builder().build())
                }
            }

            val request = OneTimeWorkRequestBuilder<WatchFaceSyncWorker>()
                .setInputData(workDataOf(KEY_FORCE_UPDATE to forceUpdate))
                .build()
            val policy = if (forceUpdate) {
                ExistingWorkPolicy.REPLACE
            } else {
                ExistingWorkPolicy.KEEP
            }
            runCatching {
                WorkManager.getInstance(appContext)
                    .enqueueUniqueWork(UNIQUE_WORK_NAME, policy, request)
            }.onFailure { e ->
                Log.w(TAG, "Failed to enqueue watch face sync work (force=$forceUpdate)", e)
            }
        }

        /**
         * Performs a fast metadata/version check and enqueues [WatchFaceSyncWorker] only when
         * the installed watch face APK actually needs a color or version update, avoiding
         * WorkManager overhead on hourly ticks where nothing changed.
         */
        suspend fun enqueueIfNeeded(context: Context, color: LiturgicalColor) {
            val appContext = context.applicationContext
            val userManager = appContext.getSystemService(UserManager::class.java)
            if (userManager != null && !userManager.isUserUnlocked) return
            val controller = WatchFacePushController(appContext)
            if (!controller.isSupported()) return
            val needsUpdate = withTimeoutOrNull(NEEDS_SYNC_TIMEOUT_MS) {
                controller.needsSync(color)
            } ?: false
            if (needsUpdate) {
                enqueue(appContext, forceUpdate = false)
            }
        }
    }
}
