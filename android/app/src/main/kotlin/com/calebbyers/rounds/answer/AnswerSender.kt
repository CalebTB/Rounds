package com.calebbyers.rounds.answer

import org.json.JSONArray
import org.json.JSONObject

/**
 * Sends one press to `answer_from_push` with the person's own sign-in
 * (docs/sprints/act-plan.md, Decided 9), and says what became of it.
 *
 * The sign-in, when it has run out, is renewed once, and the new one is
 * written back to where the app keeps it before the answer is sent: the
 * app must find it there the next time it opens, because Supabase turns
 * down a sign-in older than the one before the latest renewal. If it can't
 * be written back, nothing more is sent. It is written only over the
 * sign-in it renewed: never where the person has signed out since, and
 * never over a sign-in the app has kept since.
 */
internal class AnswerSender(
    private val signIn: KeptSignIn,
    private val http: AnswerHttp,
    private val nowMillis: () -> Long,
    private val giveUpAfterMillis: Long = AnswerTiming.GIVE_UP_AFTER_MILLIS,
) {
    /** Never throws: anything that goes wrong is [AnswerResult.Failed]. */
    fun send(push: AnswerPush, choice: AnswerChoice): AnswerResult {
        val deadline = nowMillis() + giveUpAfterMillis
        return try {
            answer(push, choice, deadline)
        } catch (_: Exception) {
            AnswerResult.Failed
        }
    }

    private fun answer(push: AnswerPush, choice: AnswerChoice, deadline: Long): AnswerResult {
        val body = bodyOf(push, choice) ?: return AnswerResult.Failed
        var session = SignIn.kept(signIn.read()) ?: return AnswerResult.SignedOut
        var renewed = false
        if (!session.freshAt(nowMillis())) {
            session = when (val next = renew(session, deadline)) {
                is Renewal.With -> next.session
                is Renewal.Stop -> return next.result
            }
            renewed = true
        }
        var reply = http.post(ANSWER_PATH, body, session.accessToken, left(deadline))
        if (reply.status == STALE && !renewed) {
            session = when (val next = renew(session, deadline)) {
                is Renewal.With -> next.session
                is Renewal.Stop -> return next.result
            }
            reply = http.post(ANSWER_PATH, body, session.accessToken, left(deadline))
        }
        return if (reply.status == OK) outcomeOf(reply.body) else AnswerResult.Failed
    }

    private sealed interface Renewal {
        class With(val session: SignIn) : Renewal
        class Stop(val result: AnswerResult) : Renewal
    }

    /**
     * A sign-in to answer with, in place of [stale]. One press renews at a
     * time; the one that waited reads what the first kept and uses that.
     * A sign-in the server turns down is signed out, unless the app
     * renewed it in the meantime.
     */
    private fun renew(stale: SignIn, deadline: Long): Renewal {
        synchronized(oneAtATime) {
            val kept = SignIn.kept(signIn.read()) ?: return Renewal.Stop(AnswerResult.SignedOut)
            if (kept.accessToken != stale.accessToken && kept.freshAt(nowMillis())) {
                return Renewal.With(kept)
            }
            val token = kept.refreshToken ?: return Renewal.Stop(AnswerResult.SignedOut)
            val reply = http.post(
                RENEW_PATH,
                JSONObject().put("refresh_token", token).toString(),
                null,
                left(deadline),
            )
            return when (reply.status) {
                OK -> {
                    val fresh = SignIn.renewed(reply.body, nowMillis())
                        ?: return Renewal.Stop(AnswerResult.Failed)
                    keep(fresh, inPlaceOf = kept)
                }
                TURNED_DOWN -> {
                    val now = SignIn.kept(signIn.read())
                    if (now != null && now.accessToken != kept.accessToken &&
                        now.freshAt(nowMillis())
                    ) {
                        Renewal.With(now)
                    } else {
                        Renewal.Stop(AnswerResult.SignedOut)
                    }
                }
                else -> Renewal.Stop(AnswerResult.Failed)
            }
        }
    }

    /**
     * Writes [fresh] back, before anything more is sent: a failure here
     * throws. It goes over the sign-in it renewed and no other. The
     * renewal took a moment, and the person may have signed out in Rounds
     * since, or the app may have kept a sign-in of its own: a press never
     * signs anyone back in, and never writes over a newer sign-in.
     */
    private fun keep(fresh: SignIn, inPlaceOf: SignIn): Renewal {
        val now = SignIn.kept(signIn.read()) ?: return Renewal.Stop(AnswerResult.SignedOut)
        if (now.refreshToken != inPlaceOf.refreshToken) {
            return if (now.freshAt(nowMillis())) {
                Renewal.With(now)
            } else {
                Renewal.Stop(AnswerResult.Failed)
            }
        }
        signIn.write(fresh.raw)
        return Renewal.With(fresh)
    }

    /** The time left for one call. Throws when there is none. */
    private fun left(deadline: Long): Int {
        val left = deadline - nowMillis()
        check(left > 0) { "out of time" }
        return left.toInt()
    }

    companion object {
        const val ANSWER_PATH = "/rest/v1/rpc/answer_from_push"
        const val RENEW_PATH = "/auth/v1/token?grant_type=refresh_token"
        private const val OK = 200

        /** The server's answer to a sign-in that has run out. */
        private const val STALE = 401

        /** Supabase's answer to a refresh token it won't take. */
        private const val TURNED_DOWN = 400

        /** Shared by every press in the app, so two never renew at once. */
        private val oneAtATime = Any()

        /** What a press sends, or null when the push lacks what it needs. */
        fun bodyOf(push: AnswerPush, choice: AnswerChoice): String? {
            if (push.kind != choice.kind) return null
            val body = JSONObject().put("answer", choice.serverName).put("sent_to", push.sentTo)
            when (choice.kind) {
                AnswerKind.PLAN -> body.put("event_id", push.eventId)
                AnswerKind.HEADCOUNT -> body.put("headcount_id", push.headcountId)
            }
            return body.toString()
        }

        /** The outcome in the server's reply. One it doesn't know is
         *  [AnswerResult.Failed]. */
        fun outcomeOf(reply: String): AnswerResult {
            val trimmed = reply.trim()
            val json = if (trimmed.startsWith("[")) {
                JSONArray(trimmed).optJSONObject(0) ?: return AnswerResult.Failed
            } else {
                JSONObject(trimmed)
            }
            fun text(key: String) = (json.opt(key) as? String)?.takeIf { it.isNotEmpty() }
            return when (text("outcome")) {
                "saved" -> AnswerResult.Saved(text("title"))
                "cancelled" -> AnswerResult.Cancelled(text("title"))
                "past" -> AnswerResult.Past(text("title"))
                "closed" -> AnswerResult.Closed(text("title"), text("event_id"))
                "gone" -> AnswerResult.Gone
                "other_account" -> AnswerResult.OtherAccount
                else -> AnswerResult.Failed
            }
        }
    }
}
