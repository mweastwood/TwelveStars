package com.mweastwood.twelve_stars.wear.watchfacepush

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.PersistableBundle
import android.os.UserManager
import android.util.Log
import com.mweastwood.twelve_stars.wear.R
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import com.mweastwood.twelve_stars.wear.data.LiturgicalRepository
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import java.io.IOException
import java.time.LocalDate

/**
 * Lightweight [JobService] that pushes the matching liturgical-color Watch Face Format APK
 * via Watch Face Push outside BroadcastReceiver ANR windows and with OS process-lifetime
 * guarantees, without pulling in WorkManager/Room or startup ContentProvider overhead.
 */
class WatchFaceSyncJobService : JobService() {
    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var activeJob: Job? = null

    internal var syncRunner: suspend (Context, Boolean) -> Unit = { ctx, force ->
        executeSync(ctx, force)
    }
    internal var jobFinishedCallback: (JobParameters, Boolean) -> Unit = { params, wantsReschedule ->
        jobFinished(params, wantsReschedule)
    }

    override fun onStartJob(params: JobParameters): Boolean {
        val userManager = applicationContext.getSystemService(UserManager::class.java)
        if (userManager != null && !userManager.isUserUnlocked) {
            return false
        }

        val forceUpdate = params.extras.getBoolean(KEY_FORCE_UPDATE, false)
        activeJob?.cancel()
        val job = serviceScope.launch(start = CoroutineStart.LAZY) {
            var wantsReschedule = false
            try {
                syncRunner(applicationContext, forceUpdate)
                withContext(Dispatchers.IO) {
                    resetConsecutiveFailures(applicationContext)
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                coroutineContext.ensureActive()
                val failures = withContext(Dispatchers.IO) {
                    incrementConsecutiveFailures(applicationContext)
                }
                val retryable = e !is IllegalArgumentException &&
                    e !is IllegalStateException &&
                    e !is SecurityException
                wantsReschedule = retryable && failures <= MAX_RETRIES
                Log.w(
                    TAG,
                    "Watch face sync job failed (failure=$failures, force=$forceUpdate, reschedule=$wantsReschedule)",
                    e,
                )
            } finally {
                if (activeJob === coroutineContext[Job]) {
                    activeJob = null
                }
            }
            if (isActive) {
                jobFinishedCallback(params, wantsReschedule)
            }
        }
        activeJob = job
        job.start()
        return true
    }

    override fun onStopJob(params: JobParameters): Boolean {
        activeJob?.cancel()
        activeJob = null
        // System preempted the job before completion; ask JobScheduler to reschedule.
        return true
    }

    override fun onDestroy() {
        serviceScope.cancel()
        super.onDestroy()
    }

    companion object {
        private const val TAG = "WatchFaceSyncJobService"
        private const val PREFS_NAME = "watchface_sync_job"
        private const val KEY_CONSECUTIVE_FAILURES = "consecutive_failures"
        const val JOB_ID = 12_001
        const val KEY_FORCE_UPDATE = "force_update"
        internal const val MAX_RETRIES = 2
        private const val INITIAL_BACKOFF_MS = 30_000L
        private const val NEEDS_SYNC_TIMEOUT_MS = 4_000L

        internal fun resetConsecutiveFailures(context: Context) {
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_CONSECUTIVE_FAILURES, 0)
                .apply()
        }

        internal fun incrementConsecutiveFailures(context: Context): Int {
            val prefs = context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val next = prefs.getInt(KEY_CONSECUTIVE_FAILURES, 0) + 1
            prefs.edit().putInt(KEY_CONSECUTIVE_FAILURES, next).commit()
            return next
        }

        internal fun getConsecutiveFailures(context: Context): Int =
            context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getInt(KEY_CONSECUTIVE_FAILURES, 0)

        fun enqueue(context: Context, forceUpdate: Boolean) {
            val appContext = context.applicationContext
            val userManager = appContext.getSystemService(UserManager::class.java)
            if (userManager != null && !userManager.isUserUnlocked) return

            val scheduler = appContext.getSystemService(JobScheduler::class.java) ?: return
            if (!forceUpdate && scheduler.getPendingJob(JOB_ID) != null) {
                // Keep any already-pending job (and never downgrade a pending forceUpdate=true job).
                return
            }

            resetConsecutiveFailures(appContext)
            val extras = PersistableBundle().apply {
                putBoolean(KEY_FORCE_UPDATE, forceUpdate)
            }
            val jobInfo = JobInfo.Builder(
                JOB_ID,
                ComponentName(appContext, WatchFaceSyncJobService::class.java),
            )
                .setExtras(extras)
                .setBackoffCriteria(INITIAL_BACKOFF_MS, JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                .build()

            runCatching {
                val result = scheduler.schedule(jobInfo)
                if (result != JobScheduler.RESULT_SUCCESS) {
                    Log.w(TAG, "Failed to schedule watch face sync job (force=$forceUpdate, result=$result)")
                }
            }.onFailure { e ->
                Log.w(TAG, "Failed to schedule watch face sync job (force=$forceUpdate)", e)
            }
        }

        /**
         * Performs a fast metadata/version check and schedules [WatchFaceSyncJobService] only when
         * the installed watch face APK actually needs a color or version update, avoiding
         * background job overhead on hourly ticks where nothing changed.
         */
        suspend fun enqueueIfNeeded(
            context: Context,
            color: LiturgicalColor,
            timeoutMs: Long = NEEDS_SYNC_TIMEOUT_MS,
            controllerFactory: (Context) -> WatchFacePushController = { WatchFacePushController(it) },
        ) {
            val appContext = context.applicationContext
            val userManager = appContext.getSystemService(UserManager::class.java)
            if (userManager != null && !userManager.isUserUnlocked) return
            val controller = controllerFactory(appContext)
            if (!controller.isSupported()) return
            val needsUpdate = withTimeoutOrNull(timeoutMs) {
                controller.needsSync(color)
            } ?: false
            if (needsUpdate) {
                enqueue(appContext, forceUpdate = false)
            }
        }

        internal suspend fun executeSync(
            context: Context,
            forceUpdate: Boolean,
            controller: WatchFacePushController = WatchFacePushController(context),
            todayProvider: () -> LocalDate = { LocalDate.now() },
        ) = withContext(Dispatchers.IO) {
            val userManager = context.getSystemService(UserManager::class.java)
            if (userManager != null && !userManager.isUserUnlocked) return@withContext
            if (!controller.isSupported()) return@withContext

            val dayInfo = runCatching {
                context.resources.openRawResource(R.raw.liturgical_calendar).use { stream ->
                    LiturgicalRepository.loadFromStream(stream).dayForDate(todayProvider())
                }
            }.getOrNull()

            if (forceUpdate) {
                controller.installOrUpdateWatchFace(dayInfo?.color ?: LiturgicalColor.GREEN)
            } else if (dayInfo != null) {
                val outcome = controller.syncColorIfInstalledDetailed(dayInfo.color)
                if (outcome is WatchFaceSyncOutcome.Failed) {
                    if (outcome.retryable) {
                        throw IOException("Watch face sync failed: ${outcome.reason}")
                    } else {
                        throw IllegalStateException("Watch face sync failed: ${outcome.reason}")
                    }
                }
            }
        }
    }
}
