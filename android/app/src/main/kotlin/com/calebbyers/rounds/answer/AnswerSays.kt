package com.calebbyers.rounds.answer

import com.calebbyers.rounds.generated.AnswerWords

/** What a notification shows, and where a tap on it goes ([tap] holds the
 *  keys Dart's `PushTarget.fromData` reads; empty only opens Rounds). */
internal data class Said(val title: String, val text: String, val tap: Map<String, String>)

/**
 * The words a notification changes to once a button is pressed, as the
 * `V2ActDroid` boards have them. Every word comes from the generated
 * [AnswerWords]; none is written here.
 */
internal object AnswerSays {
    /** While the answer is on its way (`V2ActDroidSaving`). */
    fun saving(push: AnswerPush): Said = Said(push.subject, AnswerWords.saving, push.tapData)

    /** What [result] says for [choice] pressed on [push]. */
    fun result(push: AnswerPush, choice: AnswerChoice, result: AnswerResult): Said {
        val headcount = choice.kind == AnswerKind.HEADCOUNT
        return when (result) {
            is AnswerResult.Saved -> saved(push, choice, result.title ?: push.subject)
            is AnswerResult.Cancelled -> Said(
                AnswerWords.cancelledTitle(result.title ?: push.subject),
                AnswerWords.notSaved,
                push.tapData,
            )
            is AnswerResult.Past -> Said(
                AnswerWords.pastTitle(result.title ?: push.subject),
                AnswerWords.notSaved,
                push.tapData,
            )
            is AnswerResult.Closed -> closed(push, result)
            AnswerResult.Gone -> Said(AnswerWords.goneTitle, AnswerWords.goneBody, emptyMap())
            AnswerResult.OtherAccount ->
                Said(AnswerWords.otherAccountTitle, AnswerWords.notSaved, emptyMap())
            AnswerResult.SignedOut -> Said(
                AnswerWords.failedTitle,
                if (headcount) {
                    AnswerWords.signedOutHeadcountBody(push.subject)
                } else {
                    AnswerWords.signedOutPlanBody(push.subject)
                },
                push.tapData,
            )
            AnswerResult.Failed -> Said(
                AnswerWords.failedTitle,
                if (headcount) {
                    AnswerWords.failedHeadcountBody(push.subject)
                } else {
                    AnswerWords.failedPlanBody(push.subject)
                },
                push.tapData,
            )
        }
    }

    private fun saved(push: AnswerPush, choice: AnswerChoice, name: String): Said {
        val planText = push.time?.let(AnswerWords::savedPlanBody) ?: AnswerWords.change
        val (title, text) = when (choice) {
            AnswerChoice.GOING -> AnswerWords.goingTitle(name) to planText
            AnswerChoice.MAYBE -> AnswerWords.maybeTitle(name) to planText
            AnswerChoice.CANT -> AnswerWords.cantTitle(name) to planText
            AnswerChoice.IN -> AnswerWords.inTitle to AnswerWords.inBody(name)
            AnswerChoice.OUT -> AnswerWords.outTitle to AnswerWords.outBody(name)
        }
        return Said(title, text, push.tapData)
    }

    /**
     * A closed headcount. One that became a plan says so, and its tap opens
     * that plan: the keys of a new plan's push, with the plan's id.
     */
    private fun closed(push: AnswerPush, result: AnswerResult.Closed): Said {
        val question = result.title ?: push.subject
        val eventId = result.eventId
            ?: return Said(AnswerWords.closedTitle, AnswerWords.closedBody(question), push.tapData)
        val tap = push.tapData.filterKeys { it == AnswerPush.GROUP_ID } +
            mapOf(AnswerPush.KIND to NEW_PLAN, AnswerPush.EVENT_ID to eventId)
        return Said(AnswerWords.nowEventTitle(question), AnswerWords.nowEventBody, tap)
    }

    /** The kind of a new plan's push (`PushKind.eventNew`), whose tap opens
     *  the plan's page. */
    private const val NEW_PLAN = "event_new"
}
