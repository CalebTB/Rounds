package com.calebbyers.rounds.answer

/**
 * The sign-in the app keeps between runs, as the one string
 * `supabase_flutter` persists. Behind this so the answer's steps can be
 * tested without the phone's protected storage.
 */
internal interface KeptSignIn {
    /** The kept sign-in, or null when nobody is signed in. Throws when the
     *  storage can't be read. */
    fun read(): String?

    /** Keeps [session] in its place. Throws when it can't be written. */
    fun write(session: String)
}
