package com.calebbyers.rounds.answer

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.graphics.drawable.Icon
import android.os.Build
import com.calebbyers.rounds.R

/**
 * The notifications Rounds draws itself on Android (the `V2ActDroid`
 * boards, Motion 65). The phone draws and times all of it; Rounds chooses
 * the words, the buttons and where a tap goes.
 *
 * One push is one notification, told from the others by [AnswerPush.tag].
 * A press changes that same notification in place, without a second sound.
 */
internal class AnswerNotifications(private val context: Context) {
    private val manager = context.getSystemService(NotificationManager::class.java)

    /** The push as it arrives, with its buttons. [sentAtMillis] is when
     *  the server sent it, when the push says. */
    fun ask(push: AnswerPush, sentAtMillis: Long?) {
        val builder = builder(push, Said(push.title, push.body, push.tapData))
        if (sentAtMillis != null) builder.setWhen(sentAtMillis)
        push.kind?.let(AnswerChoice::of)?.forEach { choice ->
            builder.addAction(
                Notification.Action.Builder(
                    null as Icon?,
                    choice.label,
                    AnswerPress(push, choice).pending(context),
                ).build(),
            )
        }
        show(push, builder)
    }

    /** The same notification with new words and no buttons. */
    fun say(push: AnswerPush, said: Said) = show(push, builder(push, said))

    /** Whether the notification is still in the shade: false once the
     *  person has swiped it away. */
    fun showing(push: AnswerPush): Boolean =
        manager.activeNotifications.any { it.tag == push.tag && it.id == ID }

    private fun show(push: AnswerPush, builder: Notification.Builder) =
        manager.notify(push.tag, ID, builder.build())

    private fun builder(push: AnswerPush, said: Said): Notification.Builder {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channel())
        } else {
            // Before Android 8 there are no channels: the notification
            // itself asks to drop in, with the phone's own sound.
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }
        return builder
            // The same icon and tint Firebase gives every other push
            // (AndroidManifest.xml).
            .setSmallIcon(R.drawable.ic_notification)
            .setColor(context.getColor(R.color.notification_coral))
            .setContentTitle(said.title)
            .setContentText(said.text)
            .setStyle(Notification.BigTextStyle().bigText(said.text))
            .setContentIntent(AnswerTap.pending(context, push.tag, said.tap))
            .setAutoCancel(true)
            .setShowWhen(true)
            .setOnlyAlertOnce(true)
    }

    /**
     * The channel these notifications are on, made on first use. High
     * importance, so one drops in with its buttons while the phone is in
     * use (`V2ActDroidPlan`).
     *
     * Its name, which Android shows in the app's notification settings, is
     * the app's own label from the manifest: the strings file has no word
     * for it yet.
     */
    private fun channel(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    context.applicationInfo.loadLabel(context.packageManager),
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
        }
        return CHANNEL
    }

    private companion object {
        const val CHANNEL = "answers"

        /** Every notification here has the same number; its tag tells it
         *  apart. */
        const val ID = 1
    }
}
