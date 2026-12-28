import UIKit
import UserNotifications
import UserNotificationsUI

/// The opened notification for a new plan, a nudge to answer and a crew
/// chat's "who's free" (act-1, Part B): Rounds draws it, with the answers
/// in a row, and a press is answered here, in the extension's own
/// process. Rounds is never started for it.
///
/// The iPhone runs this for the two categories in `Info.plist`,
/// `answer_plan` and `answer_headcount`, which the app registers with no
/// actions (`AnswerCategories` in `ios/Runner/AppDelegate.swift`).
final class NotificationViewController: UIViewController, UNNotificationContentExtension {
  private let card = AnswerCard()
  private let sender = AnswerSender(settings: ServerSettings.read())

  private var note: AnswerNote?
  private var shown: AnswerSays?
  /// How many presses there have been; the latest one's result is shown.
  private var presses = 0
  /// How many presses haven't heard back yet.
  private var onTheirWay = 0
  private var isClosed = false
  private var clock: Timer?

  /// How often the top line's time is said again.
  private static let clockEvery: TimeInterval = 30

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clear
    card.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(card)
    NSLayoutConstraint.activate([
      card.topAnchor.constraint(equalTo: view.topAnchor),
      card.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      card.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      card.bottomAnchor.constraint(equalTo: view.bottomAnchor),
    ])
    card.onAnswer = { [weak self] answer in self?.press(answer) }
    card.onOpen = { [weak self] opens in self?.open(opens) }
  }

  override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated)
    isClosed = false
    clock = Timer.scheduledTimer(withTimeInterval: Self.clockEvery, repeats: true) {
      [weak self] _ in self?.card.refreshWhenCame()
    }
  }

  override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    isClosed = true
    clock?.invalidate()
    clock = nil
    leaveListIfSettled()
  }

  func didReceive(_ notification: UNNotification) {
    // Another notification can come while this one is open. It stays the
    // one it was opened for.
    guard note == nil, shown == nil else { return }
    let content = notification.request.content
    guard let note = AnswerNote(notification) else {
      // Nothing to answer: its own words, and no row.
      card.setUp(answers: [], cameAt: notification.date)
      show(AnswerSays(title: content.title, body: content.body, row: .none, isSettled: false))
      return
    }
    self.note = note
    card.setUp(answers: note.answers, cameAt: note.cameAt)
    show(.asked(note))
    Task { [weak self, sender] in
      guard let given = await sender.given(for: note) else { return }
      await MainActor.run {
        // Not once a press has been made: its own answer is what shows.
        guard let self, self.presses == 0 else { return }
        self.show(.asked(note, given: given), moving: true)
      }
    }
  }

  private func show(_ says: AnswerSays, moving: Bool = false) {
    shown = says
    card.show(says, moving: moving)
  }

  private func press(_ answer: Answer) {
    guard let note else { return }
    presses += 1
    onTheirWay += 1
    let press = presses
    show(.saving(answer, note), moving: true)
    let alarm = UnsavedAlarm.set(for: note)

    // Asks the phone for time to finish, so closing the notification
    // doesn't cut off the answer or a renewed sign-in being kept.
    let finished = DispatchSemaphore(value: 0)
    ProcessInfo.processInfo.performExpiringActivity(withReason: "answer") { expired in
      if expired { finished.signal() } else { finished.wait() }
    }

    Task { [weak self, sender] in
      let outcome = await sender.send(answer, for: note)
      await MainActor.run { self?.finish(press, outcome, alarm: alarm, note) }
      finished.signal()
    }
  }

  private func finish(_ press: Int, _ outcome: AnswerOutcome, alarm: String, _ note: AnswerNote) {
    onTheirWay -= 1
    // Saved, or still open to say what happened itself: the new
    // notification isn't needed. Closed first and not saved: it arrives.
    var saved = false
    if case .saved = outcome { saved = true }
    if saved || !isClosed { UnsavedAlarm.takeBack(alarm) }
    // An older press that hears back late doesn't cover a newer one.
    if press == presses { show(.after(outcome, note), moving: !isClosed) }
    if isClosed { leaveListIfSettled() }
  }

  /// Once answered for good and closed, the notification leaves the list.
  private func leaveListIfSettled() {
    guard let note, onTheirWay == 0, shown?.isSettled == true else { return }
    UNUserNotificationCenter.current().removeDeliveredNotifications(
      withIdentifiers: [note.requestId])
  }

  private func open(_ opens: AnswerSays.Opens) {
    switch opens {
    case .app:
      extensionContext?.performNotificationDefaultAction()
    case .event(let id):
      guard let note, let link = OpenLink.event(id: id, groupId: note.data["group_id"] as? String)
      else {
        extensionContext?.performNotificationDefaultAction()
        return
      }
      extensionContext?.open(link) { [weak self] opened in
        guard !opened else { return }
        DispatchQueue.main.async { self?.extensionContext?.performNotificationDefaultAction() }
      }
    }
  }
}
