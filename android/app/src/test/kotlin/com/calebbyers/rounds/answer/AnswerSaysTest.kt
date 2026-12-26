package com.calebbyers.rounds.answer

import org.junit.Assert.assertEquals
import org.junit.Test

/** Each `V2ActDroid` board's words, as `parts.py` has them (`SAY`). */
class AnswerSaysTest {
    private val plan = Pushes.plan()
    private val headcount = Pushes.headcount()
    private val planTap = plan.tapData
    private val chatTap = headcount.tapData

    private fun said(push: AnswerPush, choice: AnswerChoice, result: AnswerResult) =
        AnswerSays.result(push, choice, result)

    @Test
    fun `saving keeps the plan's name over it`() {
        assertEquals(
            Said("Game night", "Saving your answer…", planTap),
            AnswerSays.saving(plan),
        )
        assertEquals("Tacos tonight?", AnswerSays.saving(headcount).title)
    }

    @Test
    fun `each plan answer says back what was saved`() {
        val saved = AnswerResult.Saved("Game night")
        val under = "Fri, Jan 8 · 7 PM. Tap to change it."

        assertEquals(
            Said("You’re going to Game night", under, planTap),
            said(plan, AnswerChoice.GOING, saved),
        )
        assertEquals(
            Said("You’re a maybe for Game night", under, planTap),
            said(plan, AnswerChoice.MAYBE, saved),
        )
        assertEquals(
            Said("You can’t make Game night", under, planTap),
            said(plan, AnswerChoice.CANT, saved),
        )
    }

    @Test
    fun `a saved answer uses the server's name for the plan when it sends one`() {
        assertEquals(
            "You’re going to Game night at Sam’s",
            said(plan, AnswerChoice.GOING, AnswerResult.Saved("Game night at Sam’s")).title,
        )
        assertEquals(
            "You’re going to Game night",
            said(plan, AnswerChoice.GOING, AnswerResult.Saved(null)).title,
        )
    }

    @Test
    fun `a nudge with no time says only how to change it`() {
        assertEquals(
            "Tap to change it.",
            said(Pushes.plan("when" to null), AnswerChoice.GOING, AnswerResult.Saved(null)).text,
        )
    }

    @Test
    fun `each who's free answer says back what was saved`() {
        val saved = AnswerResult.Saved("Tacos tonight?")

        assertEquals(
            Said("You’re in", "“Tacos tonight?” Tap to see who else is.", chatTap),
            said(headcount, AnswerChoice.IN, saved),
        )
        assertEquals(
            Said("You’re out this time", "“Tacos tonight?” Tap to change it.", chatTap),
            said(headcount, AnswerChoice.OUT, saved),
        )
    }

    @Test
    fun `an answer that didn't go through says where to answer instead`() {
        assertEquals(
            Said(
                "That didn’t go through",
                "Your answer to Game night wasn’t saved. Tap to answer in Rounds.",
                planTap,
            ),
            said(plan, AnswerChoice.GOING, AnswerResult.Failed),
        )
        assertEquals(
            Said(
                "That didn’t go through",
                "Your answer to “Tacos tonight?” wasn’t saved. Tap to answer in crew chat.",
                chatTap,
            ),
            said(headcount, AnswerChoice.IN, AnswerResult.Failed),
        )
    }

    @Test
    fun `signed out says to sign in`() {
        assertEquals(
            Said(
                "That didn’t go through",
                "You’re signed out of Rounds. Tap to sign in and answer Game night.",
                planTap,
            ),
            said(plan, AnswerChoice.MAYBE, AnswerResult.SignedOut),
        )
        assertEquals(
            "You’re signed out of Rounds. Tap to sign in and answer “Tacos tonight?”.",
            said(headcount, AnswerChoice.OUT, AnswerResult.SignedOut).text,
        )
    }

    @Test
    fun `a cancelled or past plan says so`() {
        assertEquals(
            Said("Game night was cancelled", "Your answer wasn’t saved.", planTap),
            said(plan, AnswerChoice.GOING, AnswerResult.Cancelled("Game night")),
        )
        assertEquals(
            Said("Game night is over", "Your answer wasn’t saved.", planTap),
            said(plan, AnswerChoice.GOING, AnswerResult.Past(null)),
        )
    }

    @Test
    fun `a closed headcount says so`() {
        assertEquals(
            Said(
                "That one’s closed",
                "“Tacos tonight?” isn’t taking answers anymore, so yours wasn’t saved.",
                chatTap,
            ),
            said(headcount, AnswerChoice.IN, AnswerResult.Closed("Tacos tonight?", null)),
        )
    }

    @Test
    fun `a headcount that became a plan opens that plan`() {
        assertEquals(
            Said(
                "“Tacos tonight?” is an event now",
                "Your answer wasn’t saved. Tap to answer the event.",
                mapOf("kind" to "event_new", "event_id" to "event-7", "group_id" to "group-1"),
            ),
            said(headcount, AnswerChoice.IN, AnswerResult.Closed(null, "event-7")),
        )
    }

    @Test
    fun `something out of reach, or for another account, only opens Rounds`() {
        assertEquals(
            Said(
                "Couldn’t find that event",
                "It may be for a group you’re not in any more.",
                emptyMap(),
            ),
            said(plan, AnswerChoice.GOING, AnswerResult.Gone),
        )
        assertEquals(
            Said("This was for another account", "Your answer wasn’t saved.", emptyMap()),
            said(plan, AnswerChoice.GOING, AnswerResult.OtherAccount),
        )
    }
}
