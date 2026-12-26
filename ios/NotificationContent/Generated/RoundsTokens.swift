// GENERATED from design/tokens.json by tool/generate_native.dart.
// Do not edit. Change it there, then run: dart run tool/generate_native.dart

import UIKit

/// The colours. Each follows the phone between light and dark.
enum RoundsColors {
    static let plum = color(light: 0xFF2A1745, dark: 0xFF7250D3)
    static let coral = color(light: 0xFFFF6B4A, dark: 0xFFFF6B4A)
    static let sunny = color(light: 0xFFFFB000, dark: 0xFFFFB000)
    static let mint = color(light: 0xFF00B3A4, dark: 0xFF00B3A4)
    static let lavender = color(light: 0xFFCDBFE3, dark: 0xFF5C4792)
    static let bg = color(light: 0xFFF4F1F8, dark: 0xFF140B22)
    static let surface = color(light: 0xFFFFFFFF, dark: 0xFF20143A)
    static let fill = color(light: 0xFFE9E2F2, dark: 0xFF34264F)
    static let border = color(light: 0xFFEFE9F5, dark: 0xFF45356A)
    static let outline = color(light: 0x00FFFFFF, dark: 0xFF45356A)
    static let raised = color(light: 0xFFFFFFFF, dark: 0xFF4A3A70)
    static let text = color(light: 0xFF2A1745, dark: 0xFFF4EFFA)
    static let textMuted = color(light: 0xFF5B4A72, dark: 0xFFC0B3D7)
    static let textSubtle = color(light: 0xFF6B5F80, dark: 0xFFA99CC3)
    static let onPlum = color(light: 0xFFFFFFFF, dark: 0xFFFFFFFF)
    static let onPlumMuted = color(light: 0xFFCDBFE3, dark: 0xFFF0E9FC)
    static let onCoral = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let onSunny = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let onMint = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let mintTint = color(light: 0xFFD6F3F0, dark: 0xFF0D3A36)
    static let mintInk = color(light: 0xFF0B5E57, dark: 0xFF7DE0D5)
    static let coralTint = color(light: 0xFFFFE4DD, dark: 0xFF4C2017)
    static let coralInk = color(light: 0xFF8A2E17, dark: 0xFFFFB5A4)
    static let sunnyTint = color(light: 0xFFFFF1CC, dark: 0xFF483600)
    static let sunnyInk = color(light: 0xFF6B4A00, dark: 0xFFFFD261)
    static let danger = color(light: 0xFFB42318, dark: 0xFFFF8A78)
    static let onDanger = color(light: 0xFFFFFFFF, dark: 0xFF140B22)
    static let sky = color(light: 0xFF4AA8FF, dark: 0xFF4AA8FF)
    static let onSky = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let rose = color(light: 0xFFFF8FB1, dark: 0xFFFF8FB1)
    static let onRose = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let lime = color(light: 0xFF9BD13B, dark: 0xFF9BD13B)
    static let onLime = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let peach = color(light: 0xFFF6B98A, dark: 0xFFF6B98A)
    static let onPeach = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let berry = color(light: 0xFFC2388F, dark: 0xFFC2388F)
    static let onBerry = color(light: 0xFFFFFFFF, dark: 0xFFFFFFFF)
    static let ocean = color(light: 0xFF1F6FD6, dark: 0xFF1F6FD6)
    static let onOcean = color(light: 0xFFFFFFFF, dark: 0xFFFFFFFF)
    static let pine = color(light: 0xFF1F7A4D, dark: 0xFF1F7A4D)
    static let onPine = color(light: 0xFFFFFFFF, dark: 0xFFFFFFFF)
    static let cocoa = color(light: 0xFF8A5A3C, dark: 0xFF8A5A3C)
    static let onCocoa = color(light: 0xFFFFFFFF, dark: 0xFFFFFFFF)
    static let slate = color(light: 0xFF8A94A8, dark: 0xFF8A94A8)
    static let onSlate = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let butter = color(light: 0xFFF7E27A, dark: 0xFFF7E27A)
    static let onButter = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let memberPlum = color(light: 0xFF2A1745, dark: 0xFF7250D3)
    static let memberCoral = color(light: 0xFFFF6B4A, dark: 0xFFFF6B4A)
    static let onMemberCoral = color(light: 0xFF2A1745, dark: 0xFF140B22)
    static let memberLavender = color(light: 0xFFCDBFE3, dark: 0xFF5C4792)
    static let onMemberLavender = color(light: 0xFF2A1745, dark: 0xFFF4EFFA)
    static let scrim = color(light: 0x592A1745, dark: 0x8C000000)

    private static func color(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            let argb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat(argb >> 16 & 0xFF) / 255,
                green: CGFloat(argb >> 8 & 0xFF) / 255,
                blue: CGFloat(argb & 0xFF) / 255,
                alpha: CGFloat(argb >> 24) / 255
            )
        }
    }
}

/// The spacing steps.
enum RoundsSpacing {
    static let space1: CGFloat = 4
    static let space2: CGFloat = 8
    static let space3: CGFloat = 12
    static let space4: CGFloat = 16
    static let space5: CGFloat = 20
    static let space6: CGFloat = 24
    static let space8: CGFloat = 32
}

/// The corner radii.
enum RoundsRadii {
    static let radiusXs: CGFloat = 8
    static let radiusSm: CGFloat = 12
    static let radiusMd: CGFloat = 16
    static let radiusLg: CGFloat = 20
    static let radiusXl: CGFloat = 28
    static let radiusPill: CGFloat = 999
}

/// The sizes. Every height is a minimum: it grows with the text size.
enum RoundsSizes {
    static let tapMin: CGFloat = 44
    static let buttonLg: CGFloat = 54
    static let buttonMd: CGFloat = 44
    static let buttonSm: CGFloat = 32
    static let iconButton: CGFloat = 36
    static let rowMin: CGFloat = 56
    static let topBar: CGFloat = 44
    static let tabBar: CGFloat = 49
    static let iconMd: CGFloat = 24
    static let iconSm: CGFloat = 18
    static let avatarXs: CGFloat = 24
    static let avatarSm: CGFloat = 32
    static let avatarMd: CGFloat = 40
    static let avatarLg: CGFloat = 64
    static let fieldMin: CGFloat = 58
    static let toastMin: CGFloat = 48
    static let chipMd: CGFloat = 28
    static let chipSm: CGFloat = 24
    static let dateTile: CGFloat = 48
    static let dateTileLg: CGFloat = 56
    static let switchWidth: CGFloat = 51
    static let switchHeight: CGFloat = 31
    static let contentMax: CGFloat = 560
}

/// A text style in the phone's own font, before the person's
/// text size is applied.
struct RoundsTextStyle {
    let size: CGFloat
    let lineHeight: CGFloat
    let weight: UIFont.Weight
    let letterSpacing: CGFloat
}

enum RoundsTextStyles {
    static let largeTitle = RoundsTextStyle(
        size: 34, lineHeight: 41, weight: .bold, letterSpacing: -0.68
    )
    static let title1 = RoundsTextStyle(
        size: 28, lineHeight: 34, weight: .bold, letterSpacing: -0.56
    )
    static let title2 = RoundsTextStyle(
        size: 20, lineHeight: 25, weight: .bold, letterSpacing: -0.2
    )
    static let headline = RoundsTextStyle(
        size: 17, lineHeight: 22, weight: .semibold, letterSpacing: 0
    )
    static let body = RoundsTextStyle(
        size: 16, lineHeight: 22, weight: .regular, letterSpacing: 0
    )
    static let bodyStrong = RoundsTextStyle(
        size: 16, lineHeight: 22, weight: .semibold, letterSpacing: 0
    )
    static let callout = RoundsTextStyle(
        size: 15, lineHeight: 20, weight: .regular, letterSpacing: 0
    )
    static let calloutStrong = RoundsTextStyle(
        size: 15, lineHeight: 20, weight: .semibold, letterSpacing: 0
    )
    static let footnote = RoundsTextStyle(
        size: 13, lineHeight: 18, weight: .regular, letterSpacing: 0
    )
    static let label = RoundsTextStyle(
        size: 13, lineHeight: 18, weight: .semibold, letterSpacing: 0
    )
    static let overline = RoundsTextStyle(
        size: 13, lineHeight: 18, weight: .semibold, letterSpacing: 0.52
    )
    static let caption = RoundsTextStyle(
        size: 12, lineHeight: 16, weight: .regular, letterSpacing: 0
    )
    static let captionStrong = RoundsTextStyle(
        size: 12, lineHeight: 16, weight: .semibold, letterSpacing: 0
    )
    static let micro = RoundsTextStyle(
        size: 10, lineHeight: 12, weight: .semibold, letterSpacing: 0.4
    )
    static let amount = RoundsTextStyle(
        size: 48, lineHeight: 52, weight: .bold, letterSpacing: -1.44
    )
    static let dateDayLg = RoundsTextStyle(
        size: 24, lineHeight: 24, weight: .bold, letterSpacing: 0
    )
    static let dateDay = RoundsTextStyle(
        size: 20, lineHeight: 20, weight: .bold, letterSpacing: 0
    )
}

/// The durations, in seconds.
enum RoundsDurations {
    static let durationPress: TimeInterval = 0.09
    static let durationFast: TimeInterval = 0.2
    static let durationBase: TimeInterval = 0.45
    static let durationSlow: TimeInterval = 0.7
    static let durationStagger: TimeInterval = 0.06
    static let durationLoader: TimeInterval = 0.9
}

/// An easing curve, as the two control points of its Bézier.
struct RoundsCurve {
    let first: CGPoint
    let second: CGPoint
}

enum RoundsCurves {
    static let easePop = RoundsCurve(
        first: CGPoint(x: 0.34, y: 1.56), second: CGPoint(x: 0.64, y: 1)
    )
    static let easeGlide = RoundsCurve(
        first: CGPoint(x: 0.65, y: 0), second: CGPoint(x: 0.35, y: 1)
    )
    static let easeSettle = RoundsCurve(
        first: CGPoint(x: 0.2, y: 0.8), second: CGPoint(x: 0.2, y: 1)
    )
}
