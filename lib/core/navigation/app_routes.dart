/// Every place's path, in one list. The tabs' order and icons are in
/// `app_tabs.dart`.
abstract final class AppRoutes {
  static const home = '/home';
  static const events = '/events';
  static const crew = '/crew';

  /// The stand-in's "Sign in as" list, until Sprint 4.
  static const signInAs = '/sign-in-as';
}
