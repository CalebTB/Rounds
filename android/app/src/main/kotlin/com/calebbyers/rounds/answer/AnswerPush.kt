package com.calebbyers.rounds.answer

/** Which answers a push asks for, as `send-push` names them in `buttons`. */
internal enum class AnswerKind(val serverName: String) {
    /** A plan: Going, Maybe, Can't. */
    PLAN("answer_plan"),

    /** A "who's free": I'm in, Can't. */
    HEADCOUNT("answer_headcount");

    companion object {
        fun named(name: String?): AnswerKind? = entries.firstOrNull { it.serverName == name }
    }
}

/**
 * A push that Rounds draws itself, read from the push's data as `send-push`
 * writes it for an Android phone on 2.0 or later
 * (docs/sprints/act-1-part-a.md): data alone, with the words in `title` and
 * `body`, and `buttons` naming the answers.
 *
 * Only the keys Rounds knows are kept, so the same map can ride along on the
 * notification's buttons and its tap.
 */
internal class AnswerPush private constructor(private val data: Map<String, String>) {
    /** The words the push came with, shown until an answer is pressed. */
    val title: String get() = data.getValue(TITLE)
    val body: String get() = data.getValue(BODY)

    /** The plan's name, or the headcount's question. */
    val subject: String get() = data[SUBJECT] ?: title

    /** The plan's start, as the push writes it for this phone. Null when the
     *  push doesn't know it (a nudge), and for a headcount. */
    val time: String? get() = data[WHEN]

    /** Who the push was sent to: sent back with the answer, as `sent_to`. */
    val sentTo: String? get() = data[USER_ID]
    val eventId: String? get() = data[EVENT_ID]
    val headcountId: String? get() = data[HEADCOUNT_ID]

    /**
     * The answers to offer. Null when `buttons` is a name this build doesn't
     * know, or the push lacks what an answer has to send: then it is drawn
     * with its words and no buttons, since nothing else would draw it.
     */
    val kind: AnswerKind?
        get() = when (AnswerKind.named(data[BUTTONS])) {
            AnswerKind.PLAN -> AnswerKind.PLAN.takeIf { sentTo != null && eventId != null }
            AnswerKind.HEADCOUNT ->
                AnswerKind.HEADCOUNT.takeIf { sentTo != null && headcountId != null }
            null -> null
        }

    /**
     * What tells this notification from every other: the bell's row it was
     * sent for, and the headcount too, because a crew chat's row sends one
     * push per message and several headcounts can share it.
     */
    val tag: String
        get() = listOfNotNull(
            data[NOTIFICATION_ID] ?: eventId.takeIf { headcountId == null },
            headcountId,
        ).joinToString(":").ifEmpty { NO_TAG }

    /**
     * Where a tap goes: the keys Dart's `PushTarget.fromData` reads, as the
     * push carried them. Empty when the push named no kind, and the tap then
     * only opens Rounds.
     */
    val tapData: Map<String, String>
        get() = if (KIND in data) data.filterKeys { it in TAP_KEYS } else emptyMap()

    /** Everything kept, to carry on an intent and read back with [from]. */
    fun toMap(): Map<String, String> = data

    companion object {
        const val BUTTONS = "buttons"
        const val USER_ID = "user_id"
        const val EVENT_ID = "event_id"
        const val HEADCOUNT_ID = "headcount_id"
        const val SUBJECT = "subject"
        const val WHEN = "when"
        const val KIND = "kind"
        const val NOTIFICATION_ID = "notification_id"
        const val GROUP_ID = "group_id"
        const val TITLE = "title"
        const val BODY = "body"

        /** Every key of a push's data that Rounds reads here. */
        val KEYS = listOf(
            BUTTONS, USER_ID, EVENT_ID, HEADCOUNT_ID, SUBJECT, WHEN, KIND,
            NOTIFICATION_ID, GROUP_ID, TITLE, BODY,
        )

        /** The keys `PushTarget.fromData` reads for these pushes. */
        val TAP_KEYS = setOf(KIND, EVENT_ID, GROUP_ID, NOTIFICATION_ID)

        private const val NO_TAG = "answer"

        /**
         * The push in [data], or null when it isn't one Rounds draws: it has
         * no `buttons`, so Firebase drew it or the app's own banner shows
         * it, or it has no words to show.
         */
        fun from(data: Map<String, String?>): AnswerPush? {
            val kept = KEYS.mapNotNull { key ->
                data[key]?.takeIf { it.isNotEmpty() }?.let { key to it }
            }.toMap()
            if (BUTTONS !in kept || TITLE !in kept || BODY !in kept) return null
            return AnswerPush(kept)
        }
    }
}
