import UIKit

/// One button of the opened notification's row (boards `V2ActPlanHold`,
/// `V2ActGoing`; Motion 64): the `fill` colour with the word in `text`,
/// and once picked `plum` with its check popped in beside the word.
final class AnswerButton: UIControl {
  private let word = UILabel()
  private let check = UIImageView()
  private let content = UIStackView()

  private(set) var isPicked = false

  init(label: String) {
    super.init(frame: .zero)
    isAccessibilityElement = true
    accessibilityLabel = label
    accessibilityTraits = .button
    layer.cornerRadius = RoundsRadii.radiusMd
    layer.cornerCurve = .continuous

    word.text = label
    word.font = RoundsTextStyles.calloutStrong.font
    word.adjustsFontForContentSizeCategory = true
    word.textAlignment = .center
    word.numberOfLines = 1
    word.adjustsFontSizeToFitWidth = false
    word.lineBreakMode = .byTruncatingTail

    let weight = UIImage.SymbolConfiguration(
      font: RoundsTextStyles.calloutStrong.font, scale: .small)
    check.image = UIImage(systemName: "checkmark", withConfiguration: weight)
    check.contentMode = .scaleAspectFit
    check.setContentHuggingPriority(.required, for: .horizontal)
    check.setContentCompressionResistancePriority(.required, for: .horizontal)

    content.axis = .horizontal
    content.alignment = .center
    content.spacing = AnswerLayout.checkGap
    content.isUserInteractionEnabled = false
    content.addArrangedSubview(check)
    content.addArrangedSubview(word)
    content.translatesAutoresizingMaskIntoConstraints = false
    addSubview(content)

    let inset = RoundsSpacing.space2
    NSLayoutConstraint.activate([
      heightAnchor.constraint(greaterThanOrEqualToConstant: AnswerLayout.answerMinHeight),
      content.centerXAnchor.constraint(equalTo: centerXAnchor),
      content.centerYAnchor.constraint(equalTo: centerYAnchor),
      content.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: inset),
      content.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -inset),
      content.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: inset),
      content.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -inset),
      check.widthAnchor.constraint(equalToConstant: AnswerLayout.checkSize),
      check.heightAnchor.constraint(equalToConstant: AnswerLayout.checkSize),
    ])
    check.isHidden = true
    check.alpha = 0
    paint()
  }

  required init?(coder: NSCoder) {
    fatalError("not used")
  }

  /// Changes the button's word.
  func setLabel(_ label: String) {
    word.text = label
    accessibilityLabel = label
  }

  /// Fills or empties the button. Moving, it fades to its colour and the
  /// check pops in (Motion 64); with Reduce Motion both only fade.
  func setPicked(_ picked: Bool, moving: Bool) {
    guard picked != isPicked else { return }
    isPicked = picked
    if picked { accessibilityTraits.insert(.selected) } else { accessibilityTraits.remove(.selected) }
    guard moving else {
      check.isHidden = !picked
      check.alpha = picked ? 1 : 0
      check.transform = .identity
      paint()
      return
    }
    AnswerMotion.fade { self.paint() }
    if picked && !AnswerMotion.isReduced {
      check.transform = CGAffineTransform(scaleX: Self.checkFrom, y: Self.checkFrom)
    }
    AnswerMotion.move(RoundsCurves.easeSettle) {
      self.check.isHidden = !picked
      self.content.layoutIfNeeded()
    }
    AnswerMotion.move(RoundsCurves.easePop) {
      self.check.alpha = picked ? 1 : 0
      self.check.transform = .identity
    }
  }

  /// The check pops in from this much of its size, as Motion 64 draws it.
  private static let checkFrom: CGFloat = 0.6
  /// A pressed button sinks to this much of its size.
  private static let sinkTo: CGFloat = 0.97

  private func paint() {
    backgroundColor = isPicked ? RoundsColors.plum : RoundsColors.fill
    let ink = isPicked ? RoundsColors.onPlum : RoundsColors.text
    word.textColor = ink
    check.tintColor = ink
  }

  // The button sinks a little under the finger, and comes back.
  override var isHighlighted: Bool {
    didSet {
      guard oldValue != isHighlighted, !AnswerMotion.isReduced else { return }
      let scale = isHighlighted ? Self.sinkTo : 1
      UIView.animate(
        withDuration: RoundsDurations.durationPress, delay: 0,
        options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction],
        animations: { self.transform = CGAffineTransform(scaleX: scale, y: scale) })
    }
  }
}
