import '../setup/notify_ask.dart';
import '../setup/setup_stage.dart';
import 'app_routes.dart';

/// The places the setup gate sends a signed-in person.
class SetupPlaces {
  const SetupPlaces({
    required this.waiting,
    required this.profile,
    required this.join,
    required this.payLinks,
    required this.joinAfterProfile,
    required this.joining,
    required this.notify,
    required this.home,
    this.claiming = AppRoutes.guestClaiming,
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

  /// Where an invite someone tapped Join on is used (Sprint 13).
  final String joining;

  /// Allow notifications, once per phone after setup.
  final String notify;

  /// Where a guest link opened in the app is claimed (Sprint 17).
  final String claiming;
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
///
/// An invite link (Sprint 13) is left alone at every stage while no invite
/// is [pendingInvite]: it shows its own loading and states, so a cold start
/// from a link isn't bounced to the waiting place and on to the tabs. With
/// a pending invite, a profile and no group, every place leads to
/// [SetupPlaces.joining], where the invite is used.
///
/// A guest link waiting to be claimed ([claimPending], Sprint 17) leads
/// every place to [SetupPlaces.claiming] once there is a profile, with no
/// group, or past Allow notifications; no invite is pending then.
String? setupRedirect({
  required SetupStage stage,
  required String location,
  required SetupPlaces places,
  NotifyAsk notify = NotifyAsk.settled,
  String? pendingInvite,
  bool claimPending = false,
}) {
  String? goTo(String place, {Set<String> alsoFine = const {}}) =>
      location == place || alsoFine.contains(location) ? null : place;

  if (pendingInvite == null && AppRoutes.isInviteLink(location)) return null;
  switch (stage) {
    case SetupStage.signedOut:
      return null;
    case SetupStage.checking:
    case SetupStage.failed:
      return goTo(places.waiting);
    case SetupStage.needsProfile:
      return goTo(places.profile);
    case SetupStage.needsGroup:
      if (pendingInvite != null) return goTo(places.joining);
      if (claimPending) return goTo(places.claiming);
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
          if (claimPending && pendingInvite == null) {
            return goTo(places.claiming);
          }
          final inSetup = {
            places.waiting,
            places.profile,
            places.join,
            places.payLinks,
            places.joinAfterProfile,
            places.joining,
            places.notify,
            places.claiming,
          }.contains(location);
          return inSetup ? places.home : null;
      }
  }
}
