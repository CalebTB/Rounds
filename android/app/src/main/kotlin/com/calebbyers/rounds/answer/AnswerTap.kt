package com.calebbyers.rounds.answer

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import com.calebbyers.rounds.MainActivity

/**
 * A tap on a notification Rounds drew: it opens Rounds, carrying where to
 * go as the keys Dart's `PushTarget.fromData` reads.
 *
 * The data rides in the intent's extras and never as its address: the
 * app's link handling reads every intent's address as a link to open.
 */
internal object AnswerTap {
    const val ACTION = "com.calebbyers.rounds.answer.TAP"
    private const val DATA = "com.calebbyers.rounds.answer.DATA"

    /** What a tap on the notification with [tag] starts. */
    fun pending(context: Context, tag: String, data: Map<String, String>): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(ACTION)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            .putExtra(DATA, data.toBundle())
        return PendingIntent.getActivity(
            context,
            tag.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /**
     * Where the tap behind [intent] goes. Null when it isn't such a tap,
     * when it only opens Rounds, or when Android is replaying it from the
     * recent apps list.
     */
    fun dataOf(intent: Intent?): Map<String, String>? {
        if (intent?.action != ACTION) return null
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        return intent.getBundleExtra(DATA)?.toStringMap()?.takeIf { it.isNotEmpty() }
    }
}
