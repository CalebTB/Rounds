import 'package:material_ui/material_ui.dart';

import '../birthday_models.dart';
import '../birthday_repository.dart';
import '../card/birthday_card_opener.dart';
import 'envelope_memory.dart';

/// The birthday person's envelopes today, and the one way they come up
/// (bday-1, Builds 13): through the after-Home gate on a plain start
/// (`BirthdayEnvelopeShow`), or when the app comes back to Home
/// (`BirthdayEnvelopeWatch`). Both ask here, so an envelope never comes
/// up twice, nor two at once.
///
/// One envelope per card sent today, one per group, in the order the
/// server gives them, each opened by Part D's [BirthdayCardOpener] and
/// waited for before the next ("1 of 2", then "2 of 2", Decided 11).
class BirthdayEnvelopes {
  BirthdayEnvelopes({
    required this.personId,
    required BirthdayRepository repository,
    required EnvelopeMemory memory,
    required BirthdayCardOpener opener,
  }) : _repository = repository,
       _memory = memory,
       _opener = opener;

  /// Who is signed in, or null when nobody is: then nothing is due.
  final String? personId;

  final BirthdayRepository _repository;
  final EnvelopeMemory _memory;
  final BirthdayCardOpener _opener;

  bool _showing = false;

  /// Whether envelopes are up now, or about to be.
  bool get showing => _showing;

  /// The cards sent to [personId] today whose envelope hasn't come up on
  /// this phone, in turn. None while envelopes are showing, and none when
  /// the read fails: Home's card still holds the card.
  Future<List<BirthdayCard>> due() async => _showing ? const [] : _unshown();

  Future<List<BirthdayCard>> _unshown() async {
    final me = personId;
    if (me == null) return const [];
    final List<BirthdayCard> today;
    try {
      today = await _repository.cardsToday();
    } on BirthdayFailure {
      return const [];
    }
    if (today.isEmpty) return const [];
    final shown = await _memory.shown(me);
    return [
      for (final card in today)
        if (!shown.contains(card.planId)) card,
    ];
  }

  /// Shows each due envelope over [context], one after the other, each
  /// remembered as it rises (Decided 14). With two or more, each says
  /// which it is ("1 OF 2", Decided 11). [rise] false has the first
  /// already up as the launch lifts (a cold start); the next ones rise,
  /// since the first has closed. Completes once the last has closed, with
  /// how many came up; at once with 0 when envelopes are already showing.
  Future<int> showDue(BuildContext context, {bool rise = true}) async {
    final me = personId;
    if (me == null || _showing) return 0;
    _showing = true;
    var shown = 0;
    try {
      final cards = await _unshown();
      for (final (index, card) in cards.indexed) {
        if (!context.mounted) break;
        await _memory.remember(me, card.planId);
        if (!context.mounted) break;
        shown++;
        await _opener.open(
          context,
          card.planId,
          place: cards.length > 1 ? (at: index + 1, of: cards.length) : null,
          rise: rise || index > 0,
        );
      }
    } finally {
      _showing = false;
    }
    return shown;
  }
}
