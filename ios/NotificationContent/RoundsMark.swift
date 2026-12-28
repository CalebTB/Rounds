import UIKit

/// The Rounds icon on the top line, always the standard one (act-1,
/// Decided 21): plum, with the joined logo.
///
/// Drawn, not a picture, so the extension carries no image. The geometry
/// is the Logos README's, as the app switcher's card draws it
/// (`ios/Runner/AppDelegate.swift`): in a 120 box, circles of radius 34 at
/// (46, 60) and (74, 60), the lens between them in the ground's colour.
/// The app icon draws that box at 914 of its 1024 and rounds its corners
/// by 229 of them.
final class RoundsMark: UIView {
  private static let box: CGFloat = 120
  private static let boxInIcon: CGFloat = 914.0 / 1024
  private static let cornerInIcon: CGFloat = 229.0 / 1024

  /// The standard icon never follows dark: its colours are the light
  /// theme's, whatever the phone is set to.
  private static let light = UITraitCollection(userInterfaceStyle: .light)
  private static let ground = RoundsColors.plum.resolvedColor(with: light)
  private static let leftColor = RoundsColors.onPlum.resolvedColor(with: light)
  private static let rightColor = RoundsColors.coral.resolvedColor(with: light)

  private let left = CAShapeLayer()
  private let right = CAShapeLayer()
  private let lens = CAShapeLayer()
  private let lensMask = CAShapeLayer()

  override init(frame: CGRect) {
    super.init(frame: frame)
    isAccessibilityElement = false
    backgroundColor = Self.ground
    layer.cornerCurve = .continuous
    layer.masksToBounds = true
    left.fillColor = Self.leftColor.cgColor
    right.fillColor = Self.rightColor.cgColor
    lens.fillColor = Self.ground.cgColor
    lens.mask = lensMask
    layer.addSublayer(left)
    layer.addSublayer(right)
    layer.addSublayer(lens)
  }

  required init?(coder: NSCoder) {
    fatalError("not used")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    let side = min(bounds.width, bounds.height)
    layer.cornerRadius = side * Self.cornerInIcon
    let scale = side * Self.boxInIcon / Self.box
    let origin = CGPoint(
      x: bounds.midX - Self.box * scale / 2, y: bounds.midY - Self.box * scale / 2)
    func circle(_ x: CGFloat) -> CGPath {
      UIBezierPath(
        arcCenter: CGPoint(x: origin.x + x * scale, y: origin.y + 60 * scale),
        radius: 34 * scale, startAngle: 0, endAngle: 2 * .pi, clockwise: true
      ).cgPath
    }
    left.path = circle(46)
    right.path = circle(74)
    // The lens: the right circle, seen only where the left one is.
    lens.path = circle(74)
    lensMask.path = circle(46)
  }
}
