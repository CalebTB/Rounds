package com.calebbyers.rounds.answer

import java.net.InetAddress
import java.net.ServerSocket
import java.net.SocketTimeoutException
import kotlin.concurrent.thread
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Test

/** The real HTTP, against a server on this computer. */
class UrlAnswerHttpTest {
    private val server = OneReplyServer()
    private val http = UrlAnswerHttp(
        checkNotNull(AnswerServer.of("http://127.0.0.1:${server.port}/", "publishable")),
    )

    @After
    fun stop() = server.close()

    @Test
    fun `a post carries the app's key, the person's token and the body`() {
        server.reply(200, """{"outcome":"saved"}""")

        val reply = http.post(AnswerSender.ANSWER_PATH, """{"answer":"going"}""", "token-1", 2_000)

        assertEquals(HttpReply(200, """{"outcome":"saved"}"""), reply)
        assertEquals("POST /rest/v1/rpc/answer_from_push HTTP/1.1", server.requestLine)
        assertEquals("publishable", server.headers["apikey"])
        assertEquals("Bearer token-1", server.headers["authorization"])
        assertEquals("application/json", server.headers["content-type"])
        assertEquals("""{"answer":"going"}""", server.body)
    }

    @Test
    fun `a renewal goes without a token, to the address with its question mark`() {
        server.reply(200, "{}")

        http.post(AnswerSender.RENEW_PATH, """{"refresh_token":"r"}""", null, 2_000)

        assertEquals(
            "POST /auth/v1/token?grant_type=refresh_token HTTP/1.1",
            server.requestLine,
        )
        assertNull(server.headers["authorization"])
    }

    @Test
    fun `a refusal comes back with its status and what the server said`() {
        server.reply(401, """{"message":"JWT expired"}""")

        val reply = http.post(AnswerSender.ANSWER_PATH, "{}", "token-1", 2_000)

        assertEquals(HttpReply(401, """{"message":"JWT expired"}"""), reply)
    }

    @Test
    fun `a server that takes too long is given up on`() {
        server.reply(200, "{}", waitMillis = 1_500)

        assertThrows(SocketTimeoutException::class.java) {
            http.post(AnswerSender.ANSWER_PATH, "{}", "token-1", 200)
        }
    }
}

/**
 * A server on this computer that takes one request, keeps what it was
 * sent, and gives one reply. Written on a plain socket, so the tests need
 * nothing an Android build doesn't have.
 */
private class OneReplyServer {
    private val socket = ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))
    val port: Int get() = socket.localPort

    @Volatile var requestLine = ""
    @Volatile var headers = mapOf<String, String>()
    @Volatile var body = ""

    fun reply(status: Int, reply: String, waitMillis: Long = 0) {
        thread(isDaemon = true, name = "one-reply-server") {
            try {
                socket.accept().use { client ->
                    val input = client.getInputStream()
                    requestLine = line(input)
                    headers = generateSequence { line(input).takeIf { it.isNotEmpty() } }
                        .associate {
                            it.substringBefore(':').trim().lowercase() to
                                it.substringAfter(':').trim()
                        }
                    val length = headers["content-length"]?.toInt() ?: 0
                    body = ByteArray(length) { input.read().toByte() }.decodeToString()
                    Thread.sleep(waitMillis)
                    val bytes = reply.toByteArray()
                    val head = "HTTP/1.1 $status Reply\r\n" +
                        "Content-Type: application/json\r\n" +
                        "Content-Length: ${bytes.size}\r\n" +
                        "Connection: close\r\n\r\n"
                    client.getOutputStream().apply {
                        write(head.toByteArray())
                        write(bytes)
                        flush()
                    }
                }
            } catch (_: Exception) {
                // The test stopped waiting, or the server was closed.
            }
        }
    }

    private fun line(input: java.io.InputStream): String {
        val bytes = java.io.ByteArrayOutputStream()
        while (true) {
            val byte = input.read()
            if (byte < 0 || byte == '\n'.code) break
            if (byte != '\r'.code) bytes.write(byte)
        }
        return bytes.toByteArray().decodeToString()
    }

    fun close() = socket.close()
}
