package com.calebbyers.rounds.answer

import java.net.URI

/**
 * Where an answer is sent: the Supabase address and the app's publishable
 * key, the same two the app is built with (`AppConfig.supabaseUrl`,
 * `AppConfig.supabasePublishableKey`).
 */
internal data class AnswerServer(val url: String, val key: String) {
    /**
     * The key the app keeps the sign-in under, as Dart's
     * `SecureSessionStorage.sessionKeyFor` derives it:
     * `sb-<first part of the host>-auth-token`.
     */
    val sessionKey: String
        get() = "sb-${URI(url).host.lowercase().substringBefore('.')}-auth-token"

    companion object {
        /** The server for these build settings, or null when either is
         *  missing or the address isn't one. */
        fun of(url: String, key: String): AnswerServer? {
            if (url.isEmpty() || key.isEmpty()) return null
            val host = try {
                URI(url).host
            } catch (_: Exception) {
                null
            }
            return if (host.isNullOrEmpty()) null else AnswerServer(url.trimEnd('/'), key)
        }
    }
}
