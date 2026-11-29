import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether host setup is playing Motion 24 · Drawing names on [eventId]'s
/// Secret Santa, by the event's id: from the host's "Draw names" in the
/// confirm sheet until the ring has closed, or the setup has come back
/// after a failed draw.
///
/// The names are drawn, and the Secret Santa read again, usually before
/// the ring has finished closing; when that read is slower the closed ring
/// waits for it, and when it fails host setup toasts with Retry, which
/// reads it again. While this is true the screen keeps
/// `SantaHostSetup` where it is, rather than switching to the drawn state,
/// so the motion plays to its end (MotionDraw, "The ring closes into the
/// middle", then "The match card rises").
final santaDrawPlayingProvider = NotifierProvider.autoDispose
    .family<SantaDrawStage, bool, String>(SantaDrawStage.new);

/// Sets [santaDrawPlayingProvider].
class SantaDrawStage extends Notifier<bool> {
  SantaDrawStage(this.eventId);

  final String eventId;

  @override
  bool build() => false;

  /// The ring starts.
  void start() => state = true;

  /// The ring has closed, or the setup is back.
  void end() => state = false;
}
