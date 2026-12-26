package com.calebbyers.rounds.answer

import org.json.JSONObject

/** A sign-in as the app keeps it, good until [expiresAt] (seconds). */
internal fun signInJson(accessToken: String, refreshToken: String, expiresAt: Long?): String {
    val json = JSONObject()
        .put("access_token", accessToken)
        .put("refresh_token", refreshToken)
        .put("token_type", "bearer")
        .put("expires_in", 3600)
        .put("user", JSONObject().put("id", Pushes.ME))
    if (expiresAt != null) json.put("expires_at", expiresAt)
    return json.toString()
}

/** The phone's storage, in memory. Writes everything it does in [log]. */
internal class FakeKeptSignIn(var kept: String?, private val log: MutableList<String>) :
    KeptSignIn {
    var failWrites = false

    /** Runs once, on the next read: someone else changing the storage. */
    var beforeNextRead: (() -> Unit)? = null

    override fun read(): String? {
        beforeNextRead?.also { beforeNextRead = null }?.invoke()
        return kept
    }

    override fun write(session: String) {
        if (failWrites) error("the storage is closed")
        log += "kept ${SignIn.kept(session)?.accessToken}"
        kept = session
    }
}

/** The server: replies in the order given, and writes each call in [log]. */
internal class FakeAnswerHttp(private val log: MutableList<String>) : AnswerHttp {
    class Call(val path: String, val body: JSONObject, val bearer: String?, val timeoutMillis: Int)

    val calls = mutableListOf<Call>()
    private val replies = ArrayDeque<() -> HttpReply>()

    fun reply(status: Int, body: String = "{}") = apply { replies += { HttpReply(status, body) } }

    fun fail() = apply { replies += { throw java.io.IOException("no signal") } }

    override fun post(path: String, body: String, bearer: String?, timeoutMillis: Int): HttpReply {
        calls += Call(path, JSONObject(body), bearer, timeoutMillis)
        log += if (path == AnswerSender.RENEW_PATH) "renewed" else "answered as $bearer"
        return replies.removeFirst()()
    }
}
