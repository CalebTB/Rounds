package com.calebbyers.rounds.answer

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AnswerServerTest {
    private fun keyFor(url: String) = AnswerServer.of(url, "key")?.sessionKey

    /** The same keys Dart's `SecureSessionStorage.sessionKeyFor` gives. */
    @Test
    fun `the sign-in is kept under the key the app derives`() {
        assertEquals("sb-abcdefgh-auth-token", keyFor("https://abcdefgh.supabase.co"))
        assertEquals("sb-abcdefgh-auth-token", keyFor("https://ABCDefgh.supabase.co/"))
        assertEquals("sb-10-auth-token", keyFor("http://10.0.2.2:54321"))
        assertEquals("sb-192-auth-token", keyFor("http://192.168.1.88:54321"))
        assertEquals("sb-localhost-auth-token", keyFor("http://localhost:54321"))
    }

    @Test
    fun `a build with a setting missing has no server`() {
        assertNull(AnswerServer.of("", "key"))
        assertNull(AnswerServer.of("https://abcdefgh.supabase.co", ""))
        assertNull(AnswerServer.of("not an address", "key"))
        assertNull(AnswerServer.of("abcdefgh.supabase.co", "key"))
    }

    @Test
    fun `a slash at the end of the address is dropped`() {
        assertEquals(
            "https://abcdefgh.supabase.co",
            AnswerServer.of("https://abcdefgh.supabase.co/", "key")?.url,
        )
    }
}
