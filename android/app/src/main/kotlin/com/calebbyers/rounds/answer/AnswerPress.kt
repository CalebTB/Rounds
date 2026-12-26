package com.calebbyers.rounds.answer

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri

/** A press on one of a notification's buttons: which push, which button. */
internal class AnswerPress(val push: AnswerPush, val choice: AnswerChoice) {
    /**
     * What the button starts: [AnswerPressReceiver], never a screen, so
     * Rounds doesn't come to the front. In the foreground queue, so the
     * press is handled at once.
     */
    fun pending(context: Context): PendingIntent {
        val intent = Intent(ACTION, Uri.fromParts(SCHEME, push.tag, choice.name))
            .setClass(context, AnswerPressReceiver::class.java)
            .addFlags(Intent.FLAG_RECEIVER_FOREGROUND)
            .putExtra(PUSH, push.toMap().toBundle())
            .putExtra(CHOICE, choice.name)
        return PendingIntent.getBroadcast(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    companion object {
        const val ACTION = "com.calebbyers.rounds.answer.PRESS"
        private const val PUSH = "com.calebbyers.rounds.answer.PUSH"
        private const val CHOICE = "com.calebbyers.rounds.answer.CHOICE"

        /** Only makes each button's intent its own: the notification and
         *  the button are its address. */
        private const val SCHEME = "answer"

        /** The press [intent] carries, or null when it isn't one. */
        fun from(intent: Intent): AnswerPress? {
            if (intent.action != ACTION) return null
            val push = intent.getBundleExtra(PUSH)?.toStringMap()?.let(AnswerPush::from)
            val choice = AnswerChoice.named(intent.getStringExtra(CHOICE))
            if (push == null || choice == null || push.kind != choice.kind) return null
            return AnswerPress(push, choice)
        }
    }
}
