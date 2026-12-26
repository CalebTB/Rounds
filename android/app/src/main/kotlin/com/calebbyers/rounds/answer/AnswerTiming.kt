package com.calebbyers.rounds.answer

/** How long a press may take. */
internal object AnswerTiming {
    /**
     * A press gives up after this long and says it didn't go through.
     * Android gives the receiver behind a button about ten seconds before
     * it may stop the app, and on an older phone starting the app can
     * count against them, so this stays well under it.
     */
    const val GIVE_UP_AFTER_MILLIS = 7_000L
}
