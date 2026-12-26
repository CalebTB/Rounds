// GENERATED from lib/l10n/app_en.arb by tool/generate_native.dart.
// Do not edit. Change it there, then run: dart run tool/generate_native.dart
package com.calebbyers.rounds.generated

/** What a notification with answers on it says. */
internal object AnswerWords {
    const val going = "Going"
    const val maybe = "Maybe"
    const val cant = "Can’t"
    const val imIn = "I’m in"
    const val saving = "Saving your answer…"
    fun goingTitle(title: String): String =
        "You’re going to ${title}"
    fun maybeTitle(title: String): String =
        "You’re a maybe for ${title}"
    fun cantTitle(title: String): String =
        "You can’t make ${title}"
    const val inTitle = "You’re in"
    const val outTitle = "You’re out this time"
    const val failedTitle = "That didn’t go through"
    fun failedPlanBody(title: String): String =
        "Your answer to ${title} wasn’t saved. Tap to answer in Rounds."
    fun failedHeadcountBody(question: String): String =
        "Your answer to “${question}” wasn’t saved. Tap to answer in crew chat."
    const val notSaved = "Your answer wasn’t saved."
    fun cancelledTitle(title: String): String =
        "${title} was cancelled"
    fun pastTitle(title: String): String =
        "${title} is over"
    const val closedTitle = "That one’s closed"
    fun closedBody(question: String): String =
        "“${question}” isn’t taking answers anymore, so yours wasn’t saved."
    fun nowEventTitle(question: String): String =
        "“${question}” is an event now"
    const val goneTitle = "Couldn’t find that event"
    const val goneBody = "It may be for a group you’re not in any more."
    const val otherAccountTitle = "This was for another account"
    const val change = "Tap to change it."
    fun savedPlanBody(time: String): String =
        "${time}. Tap to change it."
    fun inBody(question: String): String =
        "“${question}” Tap to see who else is."
    fun outBody(question: String): String =
        "“${question}” Tap to change it."
    fun signedOutPlanBody(title: String): String =
        "You’re signed out of Rounds. Tap to sign in and answer ${title}."
    fun signedOutHeadcountBody(question: String): String =
        "You’re signed out of Rounds. Tap to sign in and answer “${question}”."
    const val nowEventBody = "Your answer wasn’t saved. Tap to answer the event."
}
