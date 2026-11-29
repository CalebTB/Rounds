/// Every place's path, in one list. The tabs' order and icons are in
/// `app_tabs.dart`.
abstract final class AppRoutes {
  static const home = '/home';
  static const events = '/events';
  static const crew = '/crew';

  /// The stand-in's "Sign in as" list, until Sprint 4.
  static const signInAs = '/sign-in-as';

  /// Where a signed-in person waits while the app finds out whether they
  /// have a profile and a group. Outside the tabs.
  static const setup = '/setup';

  /// Your profile: step 1 of 2. Outside the tabs, with no tab bar.
  static const profile = '/profile';

  /// Join or start a group, step 2 of 2, on its own: a cold start for
  /// someone with a profile and no group. Nothing is under it and it is the
  /// only step left, so it has no back arrow, and the phone's own back
  /// leaves the app (decision 17).
  static const join = '/join';

  /// Join or start a group pushed over Your profile by its Continue
  /// (Motion 10). Its back arrow returns to Your profile.
  static const joinAfterProfile = '$profile/$joinSegment';

  /// Invite to group, pushed inside the Crew tab and keeping the tab bar
  /// (decision 1). Home's Invite buttons open it on the Crew tab too, so
  /// its back button reads Crew.
  static const crewInvite = '$crew/$inviteSegment';

  /// The last part of [joinAfterProfile], for the router.
  static const joinSegment = 'join';

  /// The last part of [crewInvite], for the router.
  static const inviteSegment = 'invite';
}
