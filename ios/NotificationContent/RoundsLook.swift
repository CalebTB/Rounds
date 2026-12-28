import UIKit

/// The generated tokens (`Generated/RoundsTokens.swift`) as UIKit takes
/// them. No value is written here: each comes from a token.
extension RoundsTextStyle {
  /// The phone's own font at this style's size and weight, grown or
  /// shrunk with the person's text size.
  var font: UIFont {
    UIFontMetrics.default.scaledFont(for: .systemFont(ofSize: size, weight: weight))
  }
}

extension RoundsCurve {
  var timing: UICubicTimingParameters {
    UICubicTimingParameters(controlPoint1: first, controlPoint2: second)
  }

  var layerTiming: CAMediaTimingFunction {
    CAMediaTimingFunction(
      controlPoints: Float(first.x), Float(first.y), Float(second.x), Float(second.y))
  }
}

/// The sizes of the opened notification, each one a token. Where a board
/// draws a number no token has, the nearest token stands in, and
/// `docs/sprints/act-1-part-b.md` lists them.
enum AnswerLayout {
  /// Round the card's words and row. The boards draw 14.
  static let cardPadding = RoundsSpacing.space4
  /// Between the top line, the words and the row.
  static let sectionGap = RoundsSpacing.space3
  /// Between the title and the words under it. The boards draw 2.
  static let wordsGap = RoundsSpacing.space1
  /// Between the top line's icon, name and time, and between answers.
  static let rowGap = RoundsSpacing.space2
  /// An answer's least height. The boards draw 48, which is this token's
  /// number; it grows with the text size.
  static let answerMinHeight = RoundsSizes.toastMin
  /// The picked answer's check. The boards draw 16.
  static let checkSize = RoundsSizes.iconSm
  /// Between the check and the answer's word. The boards draw 6.
  static let checkGap = RoundsSpacing.space1
  /// The Rounds icon on the top line.
  static let markSize = RoundsSizes.iconMd
}

/// Motion 64's moves. Reduce Motion gets the fast fade alone.
enum AnswerMotion {
  static var isReduced: Bool { UIAccessibility.isReduceMotionEnabled }

  /// A fade or a colour change, at `duration-fast`.
  static func fade(_ changes: @escaping () -> Void, then: (() -> Void)? = nil) {
    UIView.animate(
      withDuration: RoundsDurations.durationFast, delay: 0,
      options: [.curveEaseInOut, .beginFromCurrentState, .allowUserInteraction],
      animations: changes, completion: { _ in then?() })
  }

  /// A move along one of the curves, at `duration-fast`. With Reduce
  /// Motion the change lands at once inside a fade.
  static func move(_ curve: RoundsCurve, _ changes: @escaping () -> Void) {
    guard !isReduced else {
      fade(changes)
      return
    }
    let animator = UIViewPropertyAnimator(
      duration: RoundsDurations.durationFast, timingParameters: curve.timing)
    animator.addAnimations(changes)
    animator.startAnimation()
  }
}
