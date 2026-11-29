import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/theme/theme.dart';

/// A wait as the boards count it down: minutes, then seconds, "1:54" and
/// "0:24". A part of a second counts as a whole one, so it never says 0:00
/// while there is still a wait.
String countdownWords(Duration left) {
  final seconds = (left.inMicroseconds / Duration.microsecondsPerSecond).ceil();
  final minutes = seconds ~/ Duration.secondsPerMinute;
  final rest = seconds % Duration.secondsPerMinute;
  return '$minutes:${rest.toString().padLeft(2, '0')}';
}

/// Builds [builder] with what is left until [until], by the `Clock`, and
/// again each time a whole second of it goes by; with null once it has
/// gone, or when there is no wait.
class Countdown extends ConsumerStatefulWidget {
  const Countdown({super.key, required this.until, required this.builder});

  final DateTime? until;
  final Widget Function(BuildContext context, Duration? left) builder;

  @override
  ConsumerState<Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<Countdown> {
  Timer? _next;

  @override
  void dispose() {
    _next?.cancel();
    super.dispose();
  }

  /// Wakes when the shown second changes: at the next whole second of
  /// [left], or when the wait is over.
  void _wakeAfter(Duration? left) {
    _next?.cancel();
    _next = null;
    if (left == null) return;
    final into = left.inMicroseconds % Duration.microsecondsPerSecond;
    _next = Timer(
      into == 0 ? SignInTiming.countdownTick : Duration(microseconds: into),
      () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final until = widget.until;
    final now = ref.watch(clockProvider).now();
    final left = until?.difference(now);
    final waiting = left != null && left > Duration.zero ? left : null;
    _wakeAfter(waiting);
    return widget.builder(context, waiting);
  }
}
