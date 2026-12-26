package com.calebbyers.rounds.answer

/** The boards' pushes (`V2ActDroid`), as `send-push` writes their data. */
internal object Pushes {
    const val GAME_NIGHT = "Game night"
    const val TACOS = "Tacos tonight?"
    const val FRIDAY = "Fri, Jan 8 · 7 PM"
    const val ME = "user-1"

    fun plan(vararg change: Pair<String, String?>): AnswerPush = pushOf(planData(*change))

    fun planData(vararg change: Pair<String, String?>): Map<String, String?> = mapOf(
        "buttons" to "answer_plan",
        "user_id" to ME,
        "event_id" to "event-1",
        "subject" to GAME_NIGHT,
        "when" to FRIDAY,
        "kind" to "event_new",
        "notification_id" to "note-1",
        "group_id" to "group-1",
        "title" to GAME_NIGHT,
        "body" to "Priya invited you. $FRIDAY.",
    ) + change

    fun headcount(vararg change: Pair<String, String?>): AnswerPush =
        pushOf(headcountData(*change))

    fun headcountData(vararg change: Pair<String, String?>): Map<String, String?> = mapOf(
        "buttons" to "answer_headcount",
        "user_id" to ME,
        "headcount_id" to "headcount-1",
        "subject" to TACOS,
        "kind" to "crew_message",
        "notification_id" to "note-2",
        "group_id" to "group-1",
        "title" to "The Usuals",
        "body" to "Jordan asked who’s free: $TACOS",
    ) + change

    private fun pushOf(data: Map<String, String?>): AnswerPush =
        checkNotNull(AnswerPush.from(data)) { "not a push Rounds draws: $data" }
}
