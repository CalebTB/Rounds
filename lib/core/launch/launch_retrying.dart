import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether No connection's Try again is running (`LaunchCheckNotifier.retry`),
/// so its button shows the loader meanwhile.
class LaunchRetrying extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool running}) => state = running;
}

final launchRetryingProvider = NotifierProvider<LaunchRetrying, bool>(
  LaunchRetrying.new,
);
