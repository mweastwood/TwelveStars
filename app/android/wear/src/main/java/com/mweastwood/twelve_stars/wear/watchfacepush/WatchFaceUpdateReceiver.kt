package com.mweastwood.twelve_stars.wear.watchfacepush

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.UserManager
import android.util.Log
import com.mweastwood.twelve_stars.wear.R
import com.mweastwood.twelve_stars.wear.data.LiturgicalColor
import com.mweastwood.twelve_stars.wear.data.LiturgicalRepository
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeout
import java.time.LocalDate

/**
 * Keeps the pushed Twelve Stars watch face up to date when the Wear OS app is upgraded
 * or when system time/timezone changes cross into a new liturgical day.
 */
class WatchFaceUpdateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val isPackageUpgrade = action == Intent.ACTION_MY_PACKAGE_REPLACED
        val isTimeChange = action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        if (!isPackageUpgrade && !isTimeChange) return

        val userManager = context.getSystemService(UserManager::class.java)
        if (userManager != null && !userManager.isUserUnlocked) return

        val controller = WatchFacePushController(context)
        if (!controller.isSupported()) return

        val pendingResult = goAsync()
        CoroutineScope(SupervisorJob() + Dispatchers.IO).launch {
            try {
                withTimeout(UPDATE_TIMEOUT_MS) {
                    val todayColor = runCatching {
                        context.resources.openRawResource(R.raw.liturgical_calendar).use { stream ->
                            LiturgicalRepository.loadFromStream(stream).dayForDate(LocalDate.now())?.color
                        }
                    }.getOrNull() ?: LiturgicalColor.GREEN
                    if (isPackageUpgrade) {
                        controller.installOrUpdateWatchFace(todayColor)
                    } else {
                        controller.syncColorIfInstalled(todayColor)
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Watch face update failed for action=$action", e)
            } finally {
                pendingResult.finish()
            }
        }
    }

    companion object {
        private const val TAG = "WatchFaceUpdateReceiver"
        private const val UPDATE_TIMEOUT_MS = 25_000L
    }
}
