import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'start_up_arrival.dart';
import 'welcome_intro_signal.dart';

/// Whether this start of the app is the phone's first open, read before
/// the first frame (`LaunchSeenStore.takeFirstOpen`, in `main.dart`) and
/// given to the app as an override. False until told, so an app started
/// without it, as every test is, never plays Motion 1.
final firstOpenProvider = Provider<bool>((ref) => false);

/// Whether a signed-in start plays Motion 25 · Starting up: told by
/// `main.dart`. False until told, so an app started without it, as every
/// test is, opens straight onto its screen; the launch's own tests turn it
/// on, as `main.dart` does.
final startUpMotionProvider = Provider<bool>((ref) => false);

/// The one signal from the launch cover to Welcome, for the life of the
/// app: Motion 1 plays once, on the first open.
final welcomeIntroSignalProvider = Provider<WelcomeIntroSignal>((ref) {
  final signal = WelcomeIntroSignal();
  ref.onDispose(signal.dispose);
  return signal;
});

/// The one signal from the launch cover to Home for Motion 25, for the
/// life of the app: one cold start, one arrival.
final startUpArrivalProvider = Provider<StartUpArrival>((ref) {
  final arrival = StartUpArrival();
  ref.onDispose(arrival.dispose);
  return arrival;
});

/// Whether the phone had a connection at start, read before the first
/// frame in `main.dart` (Sprint 15). True until told, so every test starts
/// online.
final onlineAtStartProvider = Provider<bool>((ref) => true);

/// Whether Home's plans are saved on this phone for the person signed in
/// at start, read before the first frame in `main.dart` (Sprint 15).
/// Offline with saved plans, Home opens with the offline banner instead of
/// No connection. False until told.
final savedPlansAtStartProvider = Provider<bool>((ref) => false);

/// Whether the launch's connection and version checks run: told by
/// `main.dart`. False until told, so an app started without it, as every
/// test is, is never stopped by them.
final launchCheckOnProvider = Provider<bool>((ref) => false);
