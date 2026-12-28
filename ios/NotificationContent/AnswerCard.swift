import UIKit

/// The inside of the opened notification, as the `V2Act` boards draw it:
/// the top line (the Rounds icon, the app's name, how long ago it came),
/// two lines of words, and the answers in a row. The iPhone draws the
/// card round it, lifts it and closes it; this fills it.
final class AnswerCard: UIView {
  /// A press on an answer that isn't the picked one.
  var onAnswer: ((Answer) -> Void)?
  /// A press on the one button that opens Rounds.
  var onOpen: ((AnswerSays.Opens) -> Void)?

  private let appName = UILabel()
  private let cameLabel = UILabel()
  private let titleLabel = UILabel()
  private let bodyLabel = UILabel()
  private let topLine = UIStackView()
  private let words = UIStackView()
  private let answersRow = UIStackView()
  private let openButton = AnswerButton(label: "")
  private let row = UIStackView()
  private let stack = UIStackView()

  private var buttons: [(answer: Answer, button: AnswerButton)] = []
  private var says: AnswerSays?
  private var opens: AnswerSays.Opens = .app
  private var cameAt = Date()

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    accessibilityContainerType = .semanticGroup
    accessibilityLabel = AnswerWords.openLabel

    appName.text = AnswerWords.appName
    for label in [appName, cameLabel] {
      label.font = RoundsTextStyles.footnote.font
      label.textColor = .secondaryLabel
    }
    cameLabel.setContentHuggingPriority(.required, for: .horizontal)
    cameLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
    titleLabel.font = RoundsTextStyles.headline.font
    bodyLabel.font = RoundsTextStyles.callout.font
    for label in [titleLabel, bodyLabel] {
      label.textColor = .label
      label.numberOfLines = 0
    }
    for label in [appName, cameLabel, titleLabel, bodyLabel] {
      label.adjustsFontForContentSizeCategory = true
    }

    let mark = RoundsMark()
    mark.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      mark.widthAnchor.constraint(equalToConstant: AnswerLayout.markSize),
      mark.heightAnchor.constraint(equalToConstant: AnswerLayout.markSize),
    ])
    topLine.axis = .horizontal
    topLine.alignment = .center
    topLine.spacing = AnswerLayout.rowGap
    [mark, appName, cameLabel].forEach(topLine.addArrangedSubview)
    // VoiceOver reads the top line as one thing: "Rounds, 2 hours ago".
    topLine.isAccessibilityElement = true
    topLine.accessibilityTraits = .staticText

    words.axis = .vertical
    words.spacing = AnswerLayout.wordsGap
    [titleLabel, bodyLabel].forEach(words.addArrangedSubview)

    answersRow.distribution = .fillEqually
    answersRow.spacing = AnswerLayout.rowGap
    answersRow.accessibilityContainerType = .semanticGroup
    answersRow.accessibilityLabel = AnswerWords.answersLabel
    openButton.addTarget(self, action: #selector(openPressed), for: .touchUpInside)
    openButton.isHidden = true
    row.axis = .vertical
    [answersRow, openButton].forEach(row.addArrangedSubview)

    stack.axis = .vertical
    stack.spacing = AnswerLayout.sectionGap
    [topLine, words, row].forEach(stack.addArrangedSubview)
    stack.translatesAutoresizingMaskIntoConstraints = false
    addSubview(stack)
    let inset = AnswerLayout.cardPadding
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: topAnchor, constant: inset),
      stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: inset),
      stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -inset),
      stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -inset),
    ])
    layOutRow()
  }

  required init?(coder: NSCoder) {
    fatalError("not used")
  }

  /// Sets the notification's answers and when it came. Once, before the
  /// first `show`.
  func setUp(answers: [Answer], cameAt: Date) {
    self.cameAt = cameAt
    buttons.forEach { $0.button.removeFromSuperview() }
    buttons = answers.map { answer in
      let button = AnswerButton(label: answer.label)
      button.addAction(
        UIAction { [weak self] _ in self?.pressed(answer) }, for: .touchUpInside)
      answersRow.addArrangedSubview(button)
      return (answer, button)
    }
    refreshWhenCame()
  }

  /// How long ago it came, said again as the minutes pass.
  func refreshWhenCame() {
    let came = WhenCame.words(for: cameAt)
    cameLabel.text = came
    topLine.accessibilityLabel = "\(AnswerWords.appName), \(came)"
  }

  /// Shows what the notification says now. Moving, the words change in
  /// place, the picked answer fills and the row closes up, as Motion 64
  /// plays them.
  func show(_ next: AnswerSays, moving: Bool) {
    let before = says
    says = next
    if before?.title != next.title || before?.body != next.body {
      let change = {
        self.titleLabel.text = next.title
        self.bodyLabel.text = next.body
      }
      if moving {
        UIView.transition(
          with: words, duration: RoundsDurations.durationFast,
          options: [.transitionCrossDissolve, .allowUserInteraction], animations: change)
        UIAccessibility.post(notification: .announcement, argument: "\(next.title). \(next.body)")
      } else {
        change()
      }
    }

    var picked: Answer?
    var showAnswers = false
    var showOpen = false
    switch next.row {
    case .answers(let answer):
      picked = answer
      showAnswers = true
    case .open(let label, let opens):
      self.opens = opens
      openButton.setLabel(label)
      showOpen = true
    case .none:
      break
    }
    for (answer, button) in buttons {
      button.setPicked(answer == picked, moving: moving)
    }
    let changeRow = {
      self.answersRow.isHidden = !showAnswers
      self.answersRow.alpha = showAnswers ? 1 : 0
      self.openButton.isHidden = !showOpen
      self.openButton.alpha = showOpen ? 1 : 0
      self.row.isHidden = !showAnswers && !showOpen
      self.stack.layoutIfNeeded()
    }
    if moving {
      AnswerMotion.move(RoundsCurves.easeSettle, changeRow)
    } else {
      changeRow()
    }
  }

  private func pressed(_ answer: Answer) {
    // Pressing the picked answer again changes nothing.
    guard case .answers(let picked) = says?.row, picked != answer else { return }
    onAnswer?(answer)
  }

  @objc private func openPressed() {
    onOpen?(opens)
  }

  // At the accessibility text sizes the answers sit one above the other,
  // so no word is cut short.
  override func traitCollectionDidChange(_ previous: UITraitCollection?) {
    super.traitCollectionDidChange(previous)
    layOutRow()
  }

  private func layOutRow() {
    let stacked = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
    answersRow.axis = stacked ? .vertical : .horizontal
  }
}
