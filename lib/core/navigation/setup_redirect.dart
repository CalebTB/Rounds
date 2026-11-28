import '../setup/setup_stage.dart';

/// The places the setup gate sends a signed-in person.
class SetupPlaces {
  const SetupPlaces({
    required this.waiting,
    required this.profile,
    required this.join,
    required this.joinAfterProfile,
    required this.home,
  });

  /// The quiet loading place, and its error state.
  final String waiting;
  final String profile;

  /// Join or start a group on its own, with nothing under it.
  final String join;

  /// Join or start a group over Your profile.
  final String joinAfterProfile;
  final String home;
}

/// Where the router sends a signed-in person, given their [stage]: Your
/// profile with no profile, Join or start a group with no group, otherwise
/// the tabs, and the waiting place while that is found out or couldn't be.
/// Returns null to stay put.
///
/// Signed out is `authRedirect`'s; this lets it be. With no group, Your
/// profile stays open, so Join's back arrow can return to it. Once in a
/// group, every setup place leads to [SetupPlaces.home].
String? setupRedirect({
  required SetupStage stage,
  required String location,
  required SetupPlaces places,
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
        alsoFine: {places.joinAfterProfile, places.profile},
      );
    case SetupStage.ready:
      final inSetup = {
        places.waiting,
        places.profile,
        places.join,
        places.joinAfterProfile,
      }.contains(location);
      return inSetup ? places.home : null;
  }
}
