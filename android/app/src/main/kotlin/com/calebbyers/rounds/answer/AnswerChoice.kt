package com.calebbyers.rounds.answer

import com.calebbyers.rounds.generated.AnswerWords

/**
 * One button on a notification: what it says, and what it sends as
 * `answer` to `answer_from_push`.
 */
internal enum class AnswerChoice(
    val kind: AnswerKind,
    val serverName: String,
    val label: String,
) {
    GOING(AnswerKind.PLAN, "going", AnswerWords.going),
    MAYBE(AnswerKind.PLAN, "maybe", AnswerWords.maybe),
    CANT(AnswerKind.PLAN, "no", AnswerWords.cant),
    IN(AnswerKind.HEADCOUNT, "in", AnswerWords.imIn),
    OUT(AnswerKind.HEADCOUNT, "out", AnswerWords.cant);

    companion object {
        /** The buttons a push of [kind] shows, in the boards' order. */
        fun of(kind: AnswerKind): List<AnswerChoice> = entries.filter { it.kind == kind }

        fun named(name: String?): AnswerChoice? = entries.firstOrNull { it.name == name }
    }
}
