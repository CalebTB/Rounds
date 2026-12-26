package com.calebbyers.rounds.answer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread

/**
 * Gets a press on a notification's button and sends the answer, with no
 * screen: Rounds doesn't come to the front, and Android starts the app's
 * process for it when Rounds is closed. Not exported: only the app's own
 * notification reaches it.
 *
 * The notification says it's saving at once, then what became of the
 * answer ([AnswerSays]). If the answer takes too long it says it didn't go
 * through, before Android would stop the app for it.
 */
class AnswerPressReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val press = AnswerPress.from(intent) ?: return
        val app = context.applicationContext
        val notifications = AnswerNotifications(app)
        notifications.say(press.push, AnswerSays.saving(press.push))

        val pending = goAsync()
        val settled = AtomicBoolean(false)
        fun settle(result: AnswerResult) {
            if (!settled.compareAndSet(false, true)) return
            try {
                // A saved answer stays quiet once its notification has been
                // swiped away. Anything else is said, even then.
                if (result !is AnswerResult.Saved || notifications.showing(press.push)) {
                    notifications.say(
                        press.push,
                        AnswerSays.result(press.push, press.choice, result),
                    )
                }
            } finally {
                pending?.finish()
            }
        }

        val main = Handler(Looper.getMainLooper())
        val giveUp = Runnable { settle(AnswerResult.Failed) }
        main.postDelayed(giveUp, AnswerTiming.GIVE_UP_AFTER_MILLIS)
        thread(name = "answer-press") {
            // Anything at all, a storage plugin that has changed under
            // this code included, is "didn't go through" and not a crash.
            val result = try {
                send(app, press)
            } catch (_: Throwable) {
                AnswerResult.Failed
            }
            main.removeCallbacks(giveUp)
            settle(result)
        }
    }

    private fun send(app: Context, press: AnswerPress): AnswerResult {
        val server = AnswerSettings.server() ?: return AnswerResult.Failed
        val sender = AnswerSender(
            signIn = SecureKeptSignIn(app, server.sessionKey),
            http = UrlAnswerHttp(server),
            nowMillis = System::currentTimeMillis,
        )
        return sender.send(press.push, press.choice)
    }
}
