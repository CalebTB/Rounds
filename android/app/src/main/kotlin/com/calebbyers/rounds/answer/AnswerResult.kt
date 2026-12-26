package com.calebbyers.rounds.answer

/**
 * What became of a press. The first six are `answer_from_push`'s outcomes
 * (docs/sprints/act-1-part-a.md); the last two are the phone's own.
 */
internal sealed interface AnswerResult {
    /** Saved, as if made in the app. [title] is the plan's name or the
     *  headcount's question, when the server sent it. */
    data class Saved(val title: String?) : AnswerResult

    /** The plan was cancelled. Nothing changed. */
    data class Cancelled(val title: String?) : AnswerResult

    /** The plan is over. Nothing changed. */
    data class Past(val title: String?) : AnswerResult

    /** The headcount is closed. Nothing changed. [eventId] is the plan it
     *  became, when it became one. */
    data class Closed(val title: String?, val eventId: String?) : AnswerResult

    /** It isn't there, or the person no longer reaches it. */
    data object Gone : AnswerResult

    /** The notification was sent to another account on this phone. */
    data object OtherAccount : AnswerResult

    /** Nobody is signed in on this phone, or the sign-in was turned down. */
    data object SignedOut : AnswerResult

    /** It didn't go through: no signal, the server said no, it took too
     *  long, or it answered something this build doesn't know. */
    data object Failed : AnswerResult
}
