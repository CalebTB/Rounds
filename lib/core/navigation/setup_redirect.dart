import '../setup/notify_ask.dart';
import '../setup/setup_stage.dart';

/// The places the setup gate sends a signed-in person.
class SetupPlaces {
  const SetupPlaces({
    required this.waiting,
    required this.profile,
    required this.join,
    required this.payLinks,
    required this.joinAfterProfile,
    required this.notify,
    required this.home,
  });

  /// The quiet loading place, and its error state.
  final String waiting;
  final String profile;

  /// Join or start a group on its own, with nothing under it.
  final String join;

  /// Pay links over Your profile (Sprint 10).
  final String payLinks;

  /// Join or start a group over Pay links and Your profile.
  final String joinAfterProfile;

  /// Allow notifications, once per phone after setup.
  final String notify;
  final String home;
}

/// Where the router sends a signed-in person, given their [stage]: Your
/// profile with no profile, Join or start a group with no group, then
/// Allow notifications while it is still to be shown on this phone
/// ([notify]), otherwise the tabs, and the waiting place while that is
/// found out or couldn't be. Returns null to stay put.
///
/// Signed out is `authRedirect`'s; this lets it be. With no group, Your
/// profile and Pay links over it stay open, so Join's back arrow can return
/// to Pay links, and Pay links' to Your profile. Once in a
/// group, every setup place leads to Allow notifications while it is
/// pending, and to [SetupPlaces.home] once it is settled; while that is
/// still being found out, the person stays where they are. Nobody reaches
/// Allow notifications any other way.
String? setupRedirect({
  required SetupStage stage,
  required String location,
  required SetupPlaces places,
  NotifyAsk notify = NotifyAsk.settled,
}) {
  String? goTo(String place, {Set<String> alsoFine = const {}}) =>
      location == place || alsoFine.contains(location) ? null : place;

  switch (stage) {
    case SetupStage.signedOut:
      return null;
    case SetupStage.checking:
    case SetupStage.failed:
      return goTo(places.waiting);
    case SetupStage.needsProfile:
      return goTo(places.profile);
    case SetupStage.needsGroup:
      return goTo(
        places.join,
        alsoFine: {places.joinAfterProfile, places.payLinks, places.profile},
      );
    case SetupStage.ready:
      switch (notify) {
        case NotifyAsk.pending:
          return goTo(places.notify);
        case NotifyAsk.unknown:
          return null;
        case NotifyAsk.settled:
          final inSetup = {
            places.waiting,
            places.profile,
            places.join,
            places.payLinks,
            places.joinAfterProfile,
            places.notify,
          }.contains(location);
          return inSetup ? places.home : null;
      }
  }
}
