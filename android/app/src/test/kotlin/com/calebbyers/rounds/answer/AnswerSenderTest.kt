package com.calebbyers.rounds.answer

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AnswerSenderTest {
    /** Jan 4, 2027, 9:41 AM Central, in milliseconds. */
    private var now = 1_799_077_260_000L
    private val nowSeconds get() = now / 1000
    private val log = mutableListOf<String>()
    private val http = FakeAnswerHttp(log)
    private val storage = FakeKeptSignIn(fresh("token-1"), log)
    private val sender = AnswerSender(storage, http, { now }, giveUpAfterMillis = 8_000)

    private fun fresh(token: String) = signInJson(token, "refresh-$token", nowSeconds + 3_000)
    private fun stale(token: String) = signInJson(token, "refresh-$token", nowSeconds - 60)
    private fun saved(title: String = Pushes.GAME_NIGHT) =
        """{"outcome":"saved","answer":"going","title":"$title"}"""

    private fun going() = sender.send(Pushes.plan(), AnswerChoice.GOING)

    @Test
    fun `a press sends the answer with the person's own sign-in`() {
        http.reply(200, saved())

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), going())

        val call = http.calls.single()
        assertEquals("/rest/v1/rpc/answer_from_push", call.path)
        assertEquals("token-1", call.bearer)
        assertEquals(
            mapOf("answer" to "going", "sent_to" to Pushes.ME, "event_id" to "event-1"),
            call.body.keys().asSequence().associateWith { call.body.getString(it) },
        )
    }

    @Test
    fun `each plan button sends its answer`() {
        http.reply(200, saved()).reply(200, saved())

        sender.send(Pushes.plan(), AnswerChoice.MAYBE)
        sender.send(Pushes.plan(), AnswerChoice.CANT)

        assertEquals(listOf("maybe", "no"), http.calls.map { it.body.getString("answer") })
    }

    @Test
    fun `a who's free press sends the headcount`() {
        http.reply(200, """{"outcome":"saved","answer":"in","title":"Tacos tonight?"}""")
            .reply(200, """{"outcome":"saved","answer":"out"}""")

        val first = sender.send(Pushes.headcount(), AnswerChoice.IN)
        sender.send(Pushes.headcount(), AnswerChoice.OUT)

        assertEquals(AnswerResult.Saved("Tacos tonight?"), first)
        val body = http.calls.first().body
        assertEquals(
            mapOf("answer" to "in", "sent_to" to Pushes.ME, "headcount_id" to "headcount-1"),
            body.keys().asSequence().associateWith { body.getString(it) },
        )
        assertEquals("out", http.calls.last().body.getString("answer"))
    }

    @Test
    fun `a button that isn't the push's sends nothing`() {
        assertEquals(AnswerResult.Failed, sender.send(Pushes.plan(), AnswerChoice.IN))
        assertEquals(AnswerResult.Failed, sender.send(Pushes.headcount(), AnswerChoice.GOING))
        assertTrue(http.calls.isEmpty())
    }

    @Test
    fun `every outcome the server knows is told apart`() {
        fun outcome(json: String) = AnswerSender.outcomeOf(json)

        assertEquals(AnswerResult.Saved(null), outcome("""{"outcome":"saved"}"""))
        assertEquals(
            AnswerResult.Cancelled("Game night"),
            outcome("""{"outcome":"cancelled","title":"Game night"}"""),
        )
        assertEquals(
            AnswerResult.Past("Game night"),
            outcome("""{"outcome":"past","title":"Game night"}"""),
        )
        assertEquals(
            AnswerResult.Closed("Tacos tonight?", null),
            outcome("""{"outcome":"closed","title":"Tacos tonight?"}"""),
        )
        assertEquals(
            AnswerResult.Closed("Tacos tonight?", "event-7"),
            outcome("""{"outcome":"closed","title":"Tacos tonight?","event_id":"event-7"}"""),
        )
        assertEquals(AnswerResult.Gone, outcome("""{"outcome":"gone"}"""))
        assertEquals(AnswerResult.OtherAccount, outcome("""{"outcome":"other_account"}"""))
        assertEquals(AnswerResult.Saved("Game night"), outcome("[${saved()}]"))
    }

    @Test
    fun `an outcome this build doesn't know didn't go through`() {
        assertEquals(AnswerResult.Failed, AnswerSender.outcomeOf("""{"outcome":"snoozed"}"""))
        assertEquals(AnswerResult.Failed, AnswerSender.outcomeOf("{}"))
        assertEquals(AnswerResult.Failed, AnswerSender.outcomeOf("[]"))

        http.reply(200, "not json")
        assertEquals(AnswerResult.Failed, going())
    }

    @Test
    fun `anything but 200 didn't go through`() {
        http.reply(500, """{"message":"down"}""")
        assertEquals(AnswerResult.Failed, going())

        http.reply(404)
        assertEquals(AnswerResult.Failed, going())
    }

    @Test
    fun `no signal didn't go through`() {
        http.fail()

        assertEquals(AnswerResult.Failed, going())
    }

    @Test
    fun `nobody signed in is signed out, and nothing is sent`() {
        storage.kept = null
        assertEquals(AnswerResult.SignedOut, going())

        storage.kept = "{}"
        assertEquals(AnswerResult.SignedOut, going())

        assertTrue(http.calls.isEmpty())
    }

    @Test
    fun `a sign-in that ran out is renewed and kept before the answer is sent`() {
        storage.kept = stale("token-1")
        http.reply(200, fresh("token-2")).reply(200, saved())

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), going())

        assertEquals(listOf("renewed", "kept token-2", "answered as token-2"), log)
        val renewal = http.calls.first()
        assertEquals("/auth/v1/token?grant_type=refresh_token", renewal.path)
        assertNull(renewal.bearer)
        assertEquals("refresh-token-1", renewal.body.getString("refresh_token"))
        assertEquals(fresh("token-2"), storage.kept)
    }

    @Test
    fun `a sign-in about to run out is renewed too`() {
        storage.kept = signInJson("token-1", "refresh-token-1", nowSeconds + 20)
        http.reply(200, fresh("token-2")).reply(200, saved())

        going()

        assertEquals(listOf("renewed", "kept token-2", "answered as token-2"), log)
    }

    @Test
    fun `a sign-in with no expiry written counts as run out`() {
        storage.kept = signInJson("token-1", "refresh-token-1", expiresAt = null)
        http.reply(200, fresh("token-2")).reply(200, saved())

        going()

        assertEquals("renewed", log.first())
    }

    @Test
    fun `a renewal the server leaves the expiry out of is kept with one`() {
        storage.kept = stale("token-1")
        http.reply(200, signInJson("token-2", "refresh-token-2", expiresAt = null))
            .reply(200, saved())

        going()

        assertEquals(nowSeconds + 3_600, JSONObject(storage.kept!!).getLong("expires_at"))
        assertEquals("token-2", JSONObject(storage.kept!!).getString("access_token"))
    }

    @Test
    fun `if the renewed sign-in can't be kept, the answer is never sent`() {
        storage.kept = stale("token-1")
        storage.failWrites = true
        http.reply(200, fresh("token-2")).reply(200, saved())

        assertEquals(AnswerResult.Failed, going())

        assertEquals(listOf("renewed"), log)
        assertEquals(stale("token-1"), storage.kept)
    }

    @Test
    fun `a renewal that isn't a whole sign-in is not kept`() {
        storage.kept = stale("token-1")
        http.reply(200, """{"access_token":"token-2"}""")
        assertEquals(AnswerResult.Failed, going())

        val noType = JSONObject(fresh("token-2")).apply { remove("token_type") }
        http.reply(200, noType.toString())
        assertEquals(AnswerResult.Failed, going())

        val noPerson = JSONObject(fresh("token-2")).apply { remove("user") }
        http.reply(200, noPerson.toString())
        assertEquals(AnswerResult.Failed, going())

        assertEquals(listOf("renewed", "renewed", "renewed"), log)
        assertEquals(stale("token-1"), storage.kept)
    }

    @Test
    fun `the server turning a fresh-looking sign-in away renews once and sends again`() {
        http.reply(401, """{"message":"JWT expired"}""")
            .reply(200, fresh("token-2"))
            .reply(200, saved())

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), going())

        assertEquals(
            listOf("answered as token-1", "renewed", "kept token-2", "answered as token-2"),
            log,
        )
    }

    @Test
    fun `a sign-in turned away right after its renewal isn't renewed again`() {
        storage.kept = stale("token-1")
        http.reply(200, fresh("token-2")).reply(401)

        assertEquals(AnswerResult.Failed, going())

        assertEquals(listOf("renewed", "kept token-2", "answered as token-2"), log)
    }

    @Test
    fun `a refresh token the server won't take is signed out`() {
        storage.kept = stale("token-1")
        http.reply(400, """{"error_code":"refresh_token_not_found"}""")

        assertEquals(AnswerResult.SignedOut, going())

        assertEquals(listOf("renewed"), log)
        assertEquals(stale("token-1"), storage.kept)
    }

    @Test
    fun `a renewal that fails any other way didn't go through`() {
        storage.kept = stale("token-1")
        http.reply(500)
        assertEquals(AnswerResult.Failed, going())

        http.reply(429)
        assertEquals(AnswerResult.Failed, going())

        http.fail()
        assertEquals(AnswerResult.Failed, going())

        assertEquals(stale("token-1"), storage.kept)
    }

    @Test
    fun `a sign-in the app renewed in the meantime is used as it is`() {
        storage.kept = stale("token-1")
        // The first read finds it run out; before the second, the app
        // renews it.
        var reads = 0
        val watched = object : KeptSignIn by storage {
            override fun read(): String? {
                if (++reads == 2) storage.kept = fresh("token-app")
                return storage.read()
            }
        }
        http.reply(200, saved())

        val result = AnswerSender(watched, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), result)
        assertEquals(listOf("answered as token-app"), log)
    }

    @Test
    fun `turned down, but the app has renewed by then, uses the app's`() {
        storage.kept = stale("token-1")
        var reads = 0
        val watched = object : KeptSignIn by storage {
            override fun read(): String? {
                if (++reads == 3) storage.kept = fresh("token-app")
                return storage.read()
            }
        }
        http.reply(400).reply(200, saved())

        val result = AnswerSender(watched, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), result)
        assertEquals(listOf("renewed", "answered as token-app"), log)
    }

    /** [storage], with [change] made just before its [read]th read. */
    private fun changedBeforeRead(read: Int, change: () -> Unit): KeptSignIn {
        var reads = 0
        return object : KeptSignIn by storage {
            override fun read(): String? {
                if (++reads == read) change()
                return storage.read()
            }
        }
    }

    @Test
    fun `signing out while the sign-in renews is not undone by the press`() {
        storage.kept = stale("token-1")
        // The third read is the one just before the renewed sign-in is kept.
        val watched = changedBeforeRead(3) { storage.kept = null }
        http.reply(200, fresh("token-2")).reply(200, saved())

        val result = AnswerSender(watched, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.SignedOut, result)
        assertEquals(listOf("renewed"), log)
        assertNull(storage.kept)
    }

    @Test
    fun `a sign-in the app kept while this one renewed is not written over`() {
        storage.kept = stale("token-1")
        val watched = changedBeforeRead(3) { storage.kept = fresh("token-app") }
        http.reply(200, fresh("token-2")).reply(200, saved())

        val result = AnswerSender(watched, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Saved(Pushes.GAME_NIGHT), result)
        assertEquals(listOf("renewed", "answered as token-app"), log)
        assertEquals(fresh("token-app"), storage.kept)
    }

    @Test
    fun `another sign-in kept meanwhile, itself run out, is left alone`() {
        storage.kept = stale("token-1")
        val watched = changedBeforeRead(3) { storage.kept = stale("token-other") }
        http.reply(200, fresh("token-2")).reply(200, saved())

        val result = AnswerSender(watched, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Failed, result)
        assertEquals(listOf("renewed"), log)
        assertEquals(stale("token-other"), storage.kept)
    }

    @Test
    fun `each call gets only the time that is left`() {
        storage.kept = stale("token-1")
        http.reply(200, fresh("token-2")).reply(200, saved())
        val clock = generateSequence(now) { it + 1_000 }.iterator()

        AnswerSender(storage, http, { clock.next() }, giveUpAfterMillis = 8_000)
            .send(Pushes.plan(), AnswerChoice.GOING)

        val timeouts = http.calls.map { it.timeoutMillis }
        assertEquals(2, timeouts.size)
        assertTrue("$timeouts", timeouts[0] in 1..8_000 && timeouts[1] in 1 until timeouts[0])
    }

    @Test
    fun `out of time didn't go through, and nothing more is sent`() {
        storage.kept = stale("token-1")
        http.reply(200, fresh("token-2")).reply(200, saved())
        val clock = generateSequence(now) { it + 5_000 }.iterator()

        val result = AnswerSender(storage, http, { clock.next() }, giveUpAfterMillis = 8_000)
            .send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Failed, result)
        assertTrue(log.toString(), "answered as token-2" !in log)
    }

    @Test
    fun `a storage that can't be read didn't go through`() {
        val closed = object : KeptSignIn {
            override fun read(): String? = error("the storage is closed")
            override fun write(session: String) = error("the storage is closed")
        }

        val result = AnswerSender(closed, http, { now }).send(Pushes.plan(), AnswerChoice.GOING)

        assertEquals(AnswerResult.Failed, result)
        assertTrue(http.calls.isEmpty())
    }
}
