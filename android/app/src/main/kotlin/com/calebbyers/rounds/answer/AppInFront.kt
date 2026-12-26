package com.calebbyers.rounds.answer

import android.app.ActivityManager
import android.app.KeyguardManager
import android.content.Context

/**
 * Whether Rounds is open in front of the person, by the same rule
 * `firebase_messaging` uses (`isApplicationForeground`): the phone isn't on
 * its lock screen and the app's process is in the foreground.
 *
 * The same rule on purpose. `firebase_messaging` hands a push to Dart, for
 * the app's own banner, exactly when this is true, so Rounds draws a
 * notification exactly when it isn't, and a push is never shown twice or
 * not at all.
 */
internal object AppInFront {
    fun now(context: Context): Boolean {
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        if (keyguard != null && keyguard.isKeyguardLocked) return false
        val processes = context.getSystemService(ActivityManager::class.java)
            ?.runningAppProcesses ?: return false
        return processes.any {
            it.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND &&
                it.processName == context.packageName
        }
    }
}
