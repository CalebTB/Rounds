import UIKit
import UserNotifications
import UserNotificationsUI

// act-0b, the across test (throwaway, never merged).
//
// The opened notification, drawn by Rounds: the plan, and its answers in
// a row. A press is handled here, in the extension's own process. Rounds
// is not started. The answer is sent with the person's own sign-in, read
// from the Keychain item the app keeps it in, and the result shows in
// place with the row still there.
final class NotificationViewController: UIViewController, UNNotificationContentExtension {
  private static let answers = [("going", "Going"), ("maybe", "Maybe"), ("no", "Can’t")]
  private static let saved = [
    "going": "You’re going to", "maybe": "You’re a maybe for", "no": "You can’t make",
  ]

  private let titleLabel = UILabel()
  private let bodyLabel = UILabel()
  private let detailLabel = UILabel()
  private var buttons: [String: UIButton] = [:]

  private var info: [AnyHashable: Any] = [:]
  private var planTitle = "the plan"
  private var words = ""
  private var presses = 0
  private var inFlight = 0
  private let shownAt = Date()
  private var closed = false
  private var requestId = ""
  private var saved = false

  override func viewDidLoad() {
    super.viewDidLoad()
    titleLabel.font = .preferredFont(forTextStyle: .headline)
    bodyLabel.font = .preferredFont(forTextStyle: .subheadline)
    detailLabel.font = .preferredFont(forTextStyle: .caption2)
    detailLabel.textColor = .secondaryLabel
    for label in [titleLabel, bodyLabel, detailLabel] {
      label.numberOfLines = 0
      label.adjustsFontForContentSizeCategory = true
    }

    let row = UIStackView()
    row.axis = .horizontal
    row.distribution = .fillEqually
    row.spacing = 8
    for (answer, label) in Self.answers {
      var look = UIButton.Configuration.gray()
      look.title = label
      look.cornerStyle = .large
      look.titleLineBreakMode = .byTruncatingTail
      let button = UIButton(configuration: look)
      button.heightAnchor.constraint(greaterThanOrEqualToConstant: 48).isActive = true
      button.addAction(UIAction { [weak self] _ in self?.press(answer) }, for: .touchUpInside)
      buttons[answer] = button
      row.addArrangedSubview(button)
    }

    let words = UIStackView(arrangedSubviews: [titleLabel, bodyLabel])
    words.axis = .vertical
    words.spacing = 2
    let stack = UIStackView(arrangedSubviews: [words, row, detailLabel])
    stack.axis = .vertical
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 14),
      stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
      stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
      stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14),
    ])
  }

  override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    closed = true
    // Answered: the notification leaves the list once it is closed.
    if saved && inFlight == 0 { leaveList() }
    Act0bCore.log([
      "what": "ext-closed", "n": info["n"] as? String ?? "?", "inFlight": inFlight,
    ])
  }

  func didReceive(_ notification: UNNotification) {
    guard info.isEmpty else { return }
    let content = notification.request.content
    info = content.userInfo
    requestId = notification.request.identifier
    planTitle = info["event_title"] as? String ?? content.title
    words = content.body
    titleLabel.text = content.title
    bodyLabel.text = words
    detailLabel.text = "Test. Rounds is not opened by these buttons."
    Act0bCore.log([
      "what": "ext-shown", "n": info["n"] as? String ?? "?", "remote": info["aps"] != nil,
    ])
    showGiven()
  }

  private func leaveList() {
    let center = UNUserNotificationCenter.current()
    let id = requestId
    center.removeDeliveredNotifications(withIdentifiers: [id])
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
      center.getDeliveredNotifications { left in
        Act0bCore.log([
          "what": "ext-left-list", "gone": !left.contains { $0.request.identifier == id },
          "stillListed": left.count,
        ])
      }
    }
  }

  /// Shows the answer the person already gave as picked, when it can be
  /// read before they press one. Never refreshes the sign-in for this.
  private func showGiven() {
    guard let eventId = info["event_id"] as? String else { return }
    let started = Date()
    Task {
      do {
        let config = try Act0bCore.readConfig()
        let kept = try Act0bCore.readSession(config).session
        guard kept.secondsLeft > 60 else {
          Act0bCore.log(["what": "ext-given", "skipped": "sign-in is stale"])
          return
        }
        let mine = try await Act0bCore.myAnswer(config, kept, eventId: eventId)
        Act0bCore.log([
          "what": "ext-given", "mine": mine ?? "none",
          "ms": Int(Date().timeIntervalSince(started) * 1000),
        ])
        await MainActor.run { if self.presses == 0 { self.mark(chosen: mine) } }
      } catch {
        Act0bCore.log(["what": "ext-given", "error": "\(error)"])
      }
    }
  }

  private func press(_ answer: String) {
    if (info["open"] as? String) == "1" {
      Act0bCore.log(["what": "ext-open-app"])
      extensionContext?.performNotificationDefaultAction()
      return
    }
    guard let eventId = info["event_id"] as? String else {
      bodyLabel.text = "That didn’t go through. This notification names no plan."
      return
    }
    presses += 1
    inFlight += 1
    let press = presses
    let force = (info["force_refresh"] as? String) == "1"
    let slow = (info["slow"] as? String) == "1"
    let fail = (info["fail"] as? String) == "1"
    bodyLabel.text = slow ? "Saving… (slow on purpose: close this now)" : "Saving…"
    mark(chosen: nil)
    var record: [String: Any] = [
      "what": "ext-press", "n": info["n"] as? String ?? "?", "press": press, "answer": answer,
      "force": force, "slow": slow, "event": eventId, "remote": info["aps"] != nil,
      "shownForSec": (Date().timeIntervalSince(shownAt) * 10).rounded() / 10,
    ]

    // If the notification is closed before the answer saves, this is
    // what says so. Taken back the moment the answer is in.
    let alarm = "act0b-unsaved-\(UUID().uuidString)"
    Self.notify(
      id: alarm, title: "That didn’t go through",
      body: "Your answer to \(planTitle) wasn’t saved. (Test: the notification was closed first.)",
      after: 12)

    // Asks the phone for time to finish if the notification is closed
    // while the answer, or a new sign-in, is on its way.
    let done = DispatchSemaphore(value: 0)
    let n = info["n"] as? String ?? "?"
    ProcessInfo.processInfo.performExpiringActivity(withReason: "act0b answer") { expired in
      if expired {
        Act0bCore.log(["what": "ext-expired", "n": n, "press": press])
        done.signal()
      } else {
        done.wait()
      }
    }

    let started = Date()
    Task {
      defer { done.signal() }
      var failure: String?
      do {
        let config = try Act0bCore.readConfig()
        if slow {
          // Stands in for a slow network, so the notification can be
          // closed while the answer is still on its way.
          try await Task.sleep(nanoseconds: 6_000_000_000)
        }
        if fail { throw MadeToFail() }
        let before = try Act0bCore.readSession(config)
        record["markBefore"] = before.session.mark
        record["leftBeforeSec"] = before.session.secondsLeft
        record["group"] = before.group
        let fresh = try await Act0bCore.freshSession(config, force: force)
        record["refreshed"] = fresh.refreshed
        record["markAfter"] = fresh.session.mark
        record["markKept"] = fresh.keptMark
        record["wroteBack"] = fresh.keptMark == fresh.session.mark
        if let sentTo = info["user_id"] as? String, sentTo != fresh.session.userId {
          throw OtherAccount()
        }
        let row = try await Act0bCore.saveAnswer(
          config, fresh.session, eventId: eventId, answer: answer)
        record["ok"] = true
        record["updatedAt"] = row["updated_at"] as? String ?? ""
      } catch {
        record["ok"] = false
        record["error"] = "\(error)"
        failure = "\(error)"
      }
      let ms = Int(Date().timeIntervalSince(started) * 1000)
      record["ms"] = ms
      // Saved, or still open to say so itself: no need for the new
      // notification. Failed after it was closed: leave it to arrive.
      let closed = await MainActor.run { self.closed }
      record["closedFirst"] = closed
      let takeBack = failure == nil || !closed
      if takeBack {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
          withIdentifiers: [alarm])
      }
      record["alarmTakenBack"] = takeBack
      Act0bCore.log(record)
      await MainActor.run {
        self.inFlight -= 1
        if failure == nil {
          self.saved = true
          if self.closed && self.inFlight == 0 { self.leaveList() }
        }
        // An older press that comes back late doesn't overwrite a newer one.
        guard press == self.presses else { return }
        if let failure {
          self.bodyLabel.text = "That didn’t go through. \(failure)"
          self.mark(chosen: nil)
        } else {
          self.bodyLabel.text = "\(Self.saved[answer] ?? answer) \(self.planTitle)."
          self.mark(chosen: answer)
        }
        let refreshed = (record["refreshed"] as? Bool) == true
        self.detailLabel.text =
          "Test: press \(press), \(ms) ms"
          + (refreshed ? ", sign-in refreshed and kept" : ", sign-in still fresh")
          + ". Press another to change it."
      }
    }
  }

  private struct MadeToFail: Error, CustomStringConvertible {
    var description: String { "made to fail, for the test" }
  }

  private struct OtherAccount: Error, CustomStringConvertible {
    var description: String { "this was sent to someone else" }
  }

  private func mark(chosen: String?) {
    for (answer, button) in buttons {
      var look: UIButton.Configuration = answer == chosen ? .filled() : .gray()
      look.title = button.configuration?.title
      look.cornerStyle = .large
      look.titleLineBreakMode = .byTruncatingTail
      if answer == chosen { look.image = UIImage(systemName: "checkmark") }
      look.imagePadding = 4
      button.configuration = look
    }
  }

  private static func notify(id: String, title: String, body: String, after: TimeInterval) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(
        identifier: id, content: content,
        trigger: UNTimeIntervalNotificationTrigger(timeInterval: after, repeats: false))
    ) { error in
      if let error { Act0bCore.log(["what": "ext-alarm-failed", "error": "\(error)"]) }
    }
  }
}
