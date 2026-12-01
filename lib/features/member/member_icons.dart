import '../../core/widgets/widgets.dart';

/// The icons a member's profile draws, named once.
///
/// MvpMemberMenu and MvpMemberBlocked draw two icons the app doesn't have
/// yet: Block's circle with a slash (a circle at 12, 12 of radius 8.5,
/// and the path `M6 6 L18 18`) and Report's flag (the path `M6 21 V4 M6 5
/// H17.5 L15.5 9 L17.5 13 H6`), each at stroke 2 on a 24 grid. Adding them to `assets/icons/` and
/// `AppIcons` is a change to the shared icons, left to the sprint's
/// merge. Until then these stand in, the nearest the app has: the × the
/// cancelled event's banner draws, and the problem toast's alert.
abstract final class MemberIcons {
  /// Block, in the More menu and the Blocked banner. Stands in for the
  /// board's circle with a slash.
  static const block = AppIcons.close;

  /// Report, in the More menu. Stands in for the board's flag.
  static const report = AppIcons.alert;
}
