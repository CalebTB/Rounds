package com.calebbyers.rounds.answer

import com.calebbyers.rounds.BuildConfig

/**
 * The server this build answers to: `SUPABASE_URL` and
 * `SUPABASE_PUBLISHABLE_KEY` from the same settings file the app is built
 * with, which `android/app/build.gradle.kts` reads while building
 * (docs/sprints/act-plan.md, Decided 18).
 */
internal object AnswerSettings {
    /** Null only in a debug build made with no settings file, which the
     *  app can't reach a server from either. */
    fun server(): AnswerServer? =
        AnswerServer.of(BuildConfig.SUPABASE_URL, BuildConfig.SUPABASE_PUBLISHABLE_KEY)
}
