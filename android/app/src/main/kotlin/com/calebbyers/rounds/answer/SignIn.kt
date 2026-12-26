package com.calebbyers.rounds.answer

import org.json.JSONObject

/**
 * A sign-in as Supabase writes it: the JSON the app keeps
 * (`Session.toJson`), which is also what a renewal returns.
 */
internal class SignIn private constructor(
    /** Exactly what is kept, or to be kept. */
    val raw: String,
    val accessToken: String,
    val refreshToken: String?,
    private val expiresAt: Long?,
) {
    /**
     * Whether the access token still has more than [MARGIN_SECONDS] to
     * run, the margin the app's own sign-in library uses. With no expiry
     * written it counts as run out, and is renewed.
     */
    fun freshAt(nowMillis: Long): Boolean =
        expiresAt != null && expiresAt > nowMillis / 1000 + MARGIN_SECONDS

    companion object {
        private const val ACCESS_TOKEN = "access_token"
        private const val REFRESH_TOKEN = "refresh_token"
        private const val EXPIRES_AT = "expires_at"
        private const val EXPIRES_IN = "expires_in"
        private const val TOKEN_TYPE = "token_type"
        private const val USER = "user"
        const val MARGIN_SECONDS = 30L

        /** The kept sign-in in [raw]. Null when there is none, or it isn't
         *  one the app could use either. */
        fun kept(raw: String?): SignIn? {
            if (raw.isNullOrEmpty()) return null
            val json = try {
                JSONObject(raw)
            } catch (_: Exception) {
                return null
            }
            return of(json, raw)
        }

        /**
         * The sign-in a renewal returned in [body], ready to keep. Null
         * when it isn't whole: the app needs the access token and its
         * type, the next refresh token and the person to read it back
         * (`Session.fromJson`), and would sign out over anything less.
         *
         * `expires_at` is added from `expires_in` when the server left it
         * out, as the app writes it.
         */
        fun renewed(body: String, nowMillis: Long): SignIn? {
            val json = try {
                JSONObject(body)
            } catch (_: Exception) {
                return null
            }
            val whole = json.optJSONObject(USER) != null &&
                text(json, REFRESH_TOKEN) != null &&
                text(json, TOKEN_TYPE) != null
            if (!whole) return null
            if (number(json, EXPIRES_AT) == null) {
                val runsFor = number(json, EXPIRES_IN) ?: return null
                json.put(EXPIRES_AT, nowMillis / 1000 + runsFor)
                return of(json, json.toString())
            }
            return of(json, body)
        }

        private fun of(json: JSONObject, raw: String): SignIn? {
            val accessToken = text(json, ACCESS_TOKEN) ?: return null
            return SignIn(raw, accessToken, text(json, REFRESH_TOKEN), number(json, EXPIRES_AT))
        }

        private fun text(json: JSONObject, key: String): String? =
            (json.opt(key) as? String)?.takeIf { it.isNotEmpty() }

        private fun number(json: JSONObject, key: String): Long? =
            (json.opt(key) as? Number)?.toLong()
    }
}
