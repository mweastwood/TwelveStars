package com.mweastwood.twelve_stars.wear.watchfacepush

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.UserManager

/**
 * Keeps the pushed Twelve Stars watch face up to date when the Wear OS app is upgraded
 * or when system time/timezone changes cross into a new liturgical day by delegating
 * the APK push to [WatchFaceSyncJobService] outside the 10-second BroadcastReceiver ANR window.
 */
class WatchFaceUpdateReceiver internal constructor(
    private val isSupportedCheck: (Context) -> Boolean,
    private val enqueueSync: (Context, Boolean) -> Unit,
) : BroadcastReceiver() {
    constructor() : this(
        isSupportedCheck = { WatchFacePushController(it).isSupported() },
        enqueueSync = WatchFaceSyncJobService::enqueue,
    )
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val isPackageUpgrade = action == Intent.ACTION_MY_PACKAGE_REPLACED
        val isTimeChange = action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        if (!isPackageUpgrade && !isTimeChange) return

        val userManager = context.getSystemService(UserManager::class.java)
        if (userManager != null && !userManager.isUserUnlocked) return

        if (!isSupportedCheck(context)) return

        enqueueSync(context, isPackageUpgrade)
    }
}
