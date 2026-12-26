package com.calebbyers.rounds.answer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Gets every push as Google's services hand it to the app, with the app
 * closed, in the background or just started after a restart, and draws
 * the ones that carry answers ([AnswerArrival]).
 *
 * A push with answers is data alone on Android, so Firebase draws nothing
 * for it. `firebase_messaging` listens to the same broadcast with a
 * receiver of its own and still gets every push; this one only adds the
 * drawing, in Kotlin, with no Flutter engine.
 *
 * Exported because the broadcast comes from outside the app, and open only
 * to senders holding Google's own permission, as Firebase's receivers are.
 */
class AnswerPushReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != RECEIVE) return
        val extras = intent.extras ?: return
        // The same two checks `firebase_messaging` and Firebase make: a
        // broadcast that wraps another intent is about a notification, not
        // a push, and a type other than `gcm` is not a message.
        @Suppress("DEPRECATION")
        if (extras.get(WRAPPED_INTENT) is Intent) return
        val type = extras.getString(MESSAGE_TYPE)
        if (type != null && type != MESSAGE) return
        AnswerArrival.show(context, extras)
    }

    private companion object {
        const val RECEIVE = "com.google.android.c2dm.intent.RECEIVE"
        const val WRAPPED_INTENT = "wrapped_intent"
        const val MESSAGE_TYPE = "message_type"
        const val MESSAGE = "gcm"
    }
}
