package com.calebbyers.rounds.answer

import android.content.Context
import android.os.Bundle

/**
 * A push arriving on the phone: draws it, unless Rounds is open in front,
 * where the app's own banner shows it instead.
 */
internal object AnswerArrival {
    private const val MESSAGE_ID = "google.message_id"
    private const val OLD_MESSAGE_ID = "message_id"
    private const val SENT_TIME = "google.sent_time"
    private const val REMEMBERED = 10

    /** The pushes drawn last, by Firebase's id for each. */
    private val drawn = ArrayDeque<String>()

    /**
     * Draws the push in [extras], which hold its data as Firebase delivers
     * it: each key of the data as a string. Does nothing for a push with no
     * `buttons`, which isn't one Rounds draws, or for one it drew already:
     * Firebase can deliver a push twice, and the second would put the
     * buttons back on a notification that has been answered.
     */
    fun show(context: Context, extras: Bundle) {
        val push = AnswerPush.from(AnswerPush.KEYS.associateWith { extras.getString(it) })
            ?: return
        val id = extras.getString(MESSAGE_ID) ?: extras.getString(OLD_MESSAGE_ID)
        if (id != null && !firstTime(id)) return
        if (AppInFront.now(context)) return
        AnswerNotifications(context.applicationContext).ask(push, sentAt(extras))
    }

    private fun firstTime(id: String): Boolean = synchronized(drawn) {
        if (id in drawn) return false
        drawn.addLast(id)
        if (drawn.size > REMEMBERED) drawn.removeFirst()
        true
    }

    /** When the server sent it. Firebase writes it as a number or as
     *  text. */
    private fun sentAt(extras: Bundle): Long? {
        @Suppress("DEPRECATION")
        return when (val sent = extras.get(SENT_TIME)) {
            is Long -> sent
            is String -> sent.toLongOrNull()
            else -> null
        }
    }
}
