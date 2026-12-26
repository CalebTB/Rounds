package com.calebbyers.rounds.answer

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnswerPushTest {
    @Test
    fun `a new plan's push is read with its words, ids and answers`() {
        val push = Pushes.plan()

        assertEquals(Pushes.GAME_NIGHT, push.title)
        assertEquals("Priya invited you. ${Pushes.FRIDAY}.", push.body)
        assertEquals(Pushes.GAME_NIGHT, push.subject)
        assertEquals(Pushes.FRIDAY, push.time)
        assertEquals(Pushes.ME, push.sentTo)
        assertEquals("event-1", push.eventId)
        assertEquals(AnswerKind.PLAN, push.kind)
        assertEquals(
            listOf(AnswerChoice.GOING, AnswerChoice.MAYBE, AnswerChoice.CANT),
            AnswerChoice.of(AnswerKind.PLAN),
        )
    }

    @Test
    fun `a who's free push offers I'm in and Can't`() {
        val push = Pushes.headcount()

        assertEquals(AnswerKind.HEADCOUNT, push.kind)
        assertEquals("headcount-1", push.headcountId)
        assertEquals(Pushes.TACOS, push.subject)
        assertNull(push.time)
        assertEquals(
            listOf(AnswerChoice.IN, AnswerChoice.OUT),
            AnswerChoice.of(AnswerKind.HEADCOUNT),
        )
    }

    @Test
    fun `the buttons say what the boards say and send what the server takes`() {
        assertEquals(
            listOf("Going" to "going", "Maybe" to "maybe", "Can’t" to "no"),
            AnswerChoice.of(AnswerKind.PLAN).map { it.label to it.serverName },
        )
        assertEquals(
            listOf("I’m in" to "in", "Can’t" to "out"),
            AnswerChoice.of(AnswerKind.HEADCOUNT).map { it.label to it.serverName },
        )
    }

    @Test
    fun `a push with no buttons isn't one Rounds draws`() {
        assertNull(AnswerPush.from(Pushes.planData("buttons" to null)))
        assertNull(AnswerPush.from(Pushes.planData("buttons" to "")))
        assertNull(AnswerPush.from(emptyMap()))
    }

    @Test
    fun `a push with no words isn't drawn`() {
        assertNull(AnswerPush.from(Pushes.planData("title" to null)))
        assertNull(AnswerPush.from(Pushes.planData("body" to "")))
    }

    @Test
    fun `buttons this build doesn't know are drawn with words and no buttons`() {
        val push = AnswerPush.from(Pushes.planData("buttons" to "answer_something_new"))

        assertNull(push?.kind)
        assertEquals(Pushes.GAME_NIGHT, push?.title)
    }

    @Test
    fun `a push that lacks what an answer sends has no buttons`() {
        assertNull(Pushes.plan("user_id" to null).kind)
        assertNull(Pushes.plan("event_id" to null).kind)
        assertNull(Pushes.headcount("headcount_id" to null).kind)
    }

    @Test
    fun `the subject falls back to the title`() {
        assertEquals(Pushes.GAME_NIGHT, Pushes.plan("subject" to null).subject)
    }

    @Test
    fun `one push is one notification, told apart by the bell's row`() {
        assertEquals("note-1", Pushes.plan().tag)
        assertNotEquals(Pushes.plan().tag, Pushes.plan("notification_id" to "note-9").tag)
        assertEquals("event-1", Pushes.plan("notification_id" to null).tag)
    }

    @Test
    fun `headcounts that share a row are told apart by the headcount`() {
        val first = Pushes.headcount()
        val second = Pushes.headcount("headcount_id" to "headcount-2")

        assertEquals("note-2:headcount-1", first.tag)
        assertEquals("note-2:headcount-2", second.tag)
        assertEquals("headcount-1", Pushes.headcount("notification_id" to null).tag)
    }

    @Test
    fun `a tap carries the keys PushTarget reads and nothing else`() {
        assertEquals(
            mapOf(
                "kind" to "event_new",
                "event_id" to "event-1",
                "group_id" to "group-1",
                "notification_id" to "note-1",
            ),
            Pushes.plan().tapData,
        )
        assertEquals(
            mapOf(
                "kind" to "crew_message",
                "group_id" to "group-1",
                "notification_id" to "note-2",
            ),
            Pushes.headcount().tapData,
        )
    }

    @Test
    fun `a push that names no kind only opens Rounds`() {
        assertEquals(emptyMap<String, String>(), Pushes.plan("kind" to null).tapData)
    }

    @Test
    fun `what rides on an intent reads back as the same push`() {
        val push = Pushes.plan()
        val back = AnswerPush.from(push.toMap() + ("something_else" to "dropped"))

        assertEquals(push.toMap(), back?.toMap())
        assertEquals(Pushes.planData().keys, push.toMap().keys)
    }
}
