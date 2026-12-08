import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../events/rsvp_response.dart';
import '../santa/models/santa_detail.dart';

/// Whether the event page's RSVP card is asking "Join Secret Santa too?"
/// (MvpSantaEventAsk), by the event's id: true from a Going tap that asks
/// until the question is answered or closed.
final santaQuestionProvider = NotifierProvider.autoDispose
    .family<SantaQuestionController, bool, String>(SantaQuestionController.new);

/// Opens and closes the Secret Santa question under the RSVP (Motion 35 ·
/// Santa ask, Motions 36 and 37 for the answers).
///
/// Only a tap that moves the answer to Going from anything else asks, on
/// an event with Secret Santa on whose Secret Santa has loaded, isn't
/// drawn and hasn't been answered. Maybe and Can't go never ask, and
/// close a question still open. An answer either way is stored, so whoever
/// gave one is never asked again.
class SantaQuestionController extends Notifier<bool> {
  SantaQuestionController(this.eventId);

  final String eventId;

  @override
  bool build() => false;

  /// The RSVP went from [was] to [now]. [santa] is the event's Secret
  /// Santa as the page shows it: null for an event without one, and until
  /// it has loaded.
  void picked({
    required RsvpResponse? was,
    required RsvpResponse now,
    required SantaDetail? santa,
  }) {
    if (now != RsvpResponse.going) {
      state = false;
      return;
    }
    if (was == RsvpResponse.going || santa == null) return;
    if (santa.isDrawn || santa.myAnswer != null) return;
    state = true;
  }

  /// Folds the question away: it was answered, or the RSVP didn't save.
  void close() => state = false;
}
