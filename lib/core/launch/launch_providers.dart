import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'welcome_intro_signal.dart';

/// Whether this start of the app is the phone's first open, read before
/// the first frame (`LaunchSeenStore.takeFirstOpen`, in `main.dart`) and
/// given to the app as an override. False until told, so an app started
/// without it, as every test is, never plays Motion 1.
final firstOpenProvider = Provider<bool>((ref) => false);

/// The one signal from the launch cover to Welcome, for the life of the
/// app: Motion 1 plays once, on the first open.
final welcomeIntroSignalProvider = Provider<WelcomeIntroSignal>((ref) {
  final signal = WelcomeIntroSignal();
  ref.onDispose(signal.dispose);
  return signal;
});
