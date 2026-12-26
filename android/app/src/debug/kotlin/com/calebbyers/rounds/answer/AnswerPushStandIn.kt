package com.calebbyers.rounds.answer

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Stands in for a push with answers arriving, in debug builds only: `adb`
 * sends the push's data as string extras, and it is drawn exactly as a real
 * push is ([AnswerArrival]). For an emulator, and for the local stack,
 * where no real push can be sent. Open only to callers holding DUMP, as
 * `adb` does (the debug manifest):
 *
 * ```
 * adb shell am broadcast \
 *   -n com.calebbyers.rounds/.answer.AnswerPushStandIn \
 *   -a com.calebbyers.rounds.answer.STAND_IN \
 *   --es buttons answer_plan --es kind event_new \
 *   --es user_id <who it is for> --es event_id <the plan> \
 *   --es notification_id <any id> --es group_id <the group> \
 *   --es subject "Game night" --es when "Fri, Jan 8 · 7 PM" \
 *   --es title "Game night" --es body "Priya invited you. Fri, Jan 8 · 7 PM."
 * ```
 *
 * A "who's free" takes `--es buttons answer_headcount --es kind crew_message`
 * and `--es headcount_id <the headcount>` in place of the plan's.
 *
 * With Rounds open in front it draws nothing, as for a real push. The
 * app's own banner isn't reached from here: that needs a real push.
 */
class AnswerPushStandIn : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION) return
        AnswerArrival.show(context, intent.extras ?: return)
    }

    private companion object {
        const val ACTION = "com.calebbyers.rounds.answer.STAND_IN"
    }
}
