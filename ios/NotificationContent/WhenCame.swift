import Foundation

/// The top line's time: how long ago the notification came, by the rules
/// of the app's Notifications list (`inboxWhenCame` in
/// `lib/features/inbox/inbox_words.dart`), so the two read the same.
enum WhenCame {
  /// Under this many hours it is "2 hours ago"; after, the clock time.
  private static let hoursAgoUnder = 4
  private static let daysPerWeek = 7

  static func words(for came: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
    let seconds = now.timeIntervalSince(came)
    let minutes = Int(seconds / 60)
    let hours = Int(seconds / 3600)
    if minutes < 1 { return AnswerWords.now }
    if hours < 1 { return AnswerWords.minutesAgo(minutes: minutes) }
    if hours < hoursAgoUnder { return AnswerWords.hoursAgo(hours: hours) }
    let today = calendar.startOfDay(for: now)
    let cameDay = calendar.startOfDay(for: came)
    let days = calendar.dateComponents([.day], from: cameDay, to: today).day ?? 0
    if days <= 0 { return came.formatted(date: .omitted, time: .shortened) }
    if days == 1 { return AnswerWords.yesterday }
    if days < daysPerWeek { return formatted(came, "EEEE", calendar) }
    if days < daysPerWeek * 2 { return AnswerWords.lastWeek }
    let sameYear = calendar.component(.year, from: came) == calendar.component(.year, from: now)
    return formatted(came, sameYear ? "MMMd" : "yMMMd", calendar)
  }

  /// The date by one of the app's own templates, in the phone's language.
  private static func formatted(_ date: Date, _ template: String, _ calendar: Calendar) -> String {
    let formatter = DateFormatter()
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.setLocalizedDateFormatFromTemplate(template)
    return formatter.string(from: date)
  }
}
