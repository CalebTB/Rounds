package com.calebbyers.rounds.answer

import java.net.HttpURLConnection
import java.net.URI

/** What the server said back. */
internal data class HttpReply(val status: Int, val body: String)

/** One POST to the server, behind this so the answer's steps can be tested
 *  without one. */
internal interface AnswerHttp {
    /**
     * Posts [body] as JSON to [path] on the server, with the app's
     * publishable key, and [bearer] as the person's access token when it
     * has one. Throws when the server can't be reached within
     * [timeoutMillis].
     */
    fun post(path: String, body: String, bearer: String?, timeoutMillis: Int): HttpReply
}

/** [AnswerHttp] over the phone's own HTTP, with the headers the app's own
 *  calls carry. No Flutter engine and no package. */
internal class UrlAnswerHttp(private val server: AnswerServer) : AnswerHttp {
    override fun post(path: String, body: String, bearer: String?, timeoutMillis: Int): HttpReply {
        val connection = URI(server.url + path).toURL().openConnection() as HttpURLConnection
        try {
            connection.requestMethod = "POST"
            connection.connectTimeout = timeoutMillis
            connection.readTimeout = timeoutMillis
            connection.setRequestProperty("apikey", server.key)
            connection.setRequestProperty("Content-Type", "application/json")
            if (bearer != null) connection.setRequestProperty("Authorization", "Bearer $bearer")
            connection.doOutput = true
            connection.outputStream.use { it.write(body.toByteArray()) }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            return HttpReply(status, stream?.bufferedReader()?.use { it.readText() }.orEmpty())
        } finally {
            connection.disconnect()
        }
    }
}
