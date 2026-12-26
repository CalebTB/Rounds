// GENERATED from lib/l10n/app_en.arb by tool/generate_native.dart.
// Do not edit. Change it there, then run: dart run tool/generate_native.dart

/// What an opened notification says.
enum AnswerWords {
    static let appName = "Rounds"
    static let going = "Going"
    static let maybe = "Maybe"
    static let cant = "Can’t"
    static let imIn = "I’m in"
    static let saving = "Saving your answer…"
    static func goingTitle(title: String) -> String {
        "You’re going to \(title)"
    }
    static func maybeTitle(title: String) -> String {
        "You’re a maybe for \(title)"
    }
    static func cantTitle(title: String) -> String {
        "You can’t make \(title)"
    }
    static let inTitle = "You’re in"
    static let outTitle = "You’re out this time"
    static let failedTitle = "That didn’t go through"
    static func failedPlanBody(title: String) -> String {
        "Your answer to \(title) wasn’t saved. Tap to answer in Rounds."
    }
    static func failedHeadcountBody(question: String) -> String {
        "Your answer to “\(question)” wasn’t saved. Tap to answer in crew chat."
    }
    static let notSaved = "Your answer wasn’t saved."
    static func cancelledTitle(title: String) -> String {
        "\(title) was cancelled"
    }
    static func pastTitle(title: String) -> String {
        "\(title) is over"
    }
    static let closedTitle = "That one’s closed"
    static func closedBody(question: String) -> String {
        "“\(question)” isn’t taking answers anymore, so yours wasn’t saved."
    }
    static func nowEventTitle(question: String) -> String {
        "“\(question)” is an event now"
    }
    static let goneTitle = "Couldn’t find that event"
    static let goneBody = "It may be for a group you’re not in any more."
    static let otherAccountTitle = "This was for another account"
    static let now = "now"
    static let change = "Press another to change it."
    static func savedPlanBody(time: String) -> String {
        "\(time). Press another to change it."
    }
    static func savedHeadcountBody(question: String) -> String {
        "“\(question)” Press another to change it."
    }
    static let failedBody = "Your answer wasn’t saved. Check your signal and press it again."
    static let signedOutTitle = "You’re signed out"
    static func signedOutPlanBody(title: String) -> String {
        "Your answer wasn’t saved. Sign in to answer \(title)."
    }
    static func signedOutHeadcountBody(question: String) -> String {
        "Your answer wasn’t saved. Sign in to answer “\(question)”."
    }
    static let openApp = "Open Rounds"
    static let nowEventBody = "Your answer wasn’t saved. You can answer the event instead."
    static let seeEvent = "See the event"
    static let openLabel = "Notification from Rounds, open"
    static let answersLabel = "Answers"
    static func minutesAgo(minutes: Int) -> String {
        minutes == 1
            ? "1 minute ago"
            : "\(minutes) minutes ago"
    }
    static func hoursAgo(hours: Int) -> String {
        hours == 1
            ? "1 hour ago"
            : "\(hours) hours ago"
    }
    static let yesterday = "Yesterday"
    static let lastWeek = "Last week"
}
