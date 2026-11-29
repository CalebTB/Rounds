import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/theme/theme.dart';
import '../data/santa_failure.dart';
import '../data/santa_repository.dart';
import '../models/santa_answer.dart';
import '../models/santa_detail.dart';
import 'santa_providers.dart';

/// An answer the Secret Santa screen shows in place of the one the server
/// holds: [answer], null included, which is no answer.
@immutable
class PickedSantaAnswer {
  const PickedSantaAnswer(this.answer);

  final SantaAnswer? answer;

  @override
  bool operator ==(Object other) =>
      other is PickedSantaAnswer && other.answer == answer;

  @override
  int get hashCode => answer.hashCode;

  @override
  String toString() => 'PickedSantaAnswer(${answer?.name})';
}

/// The signed-in person's "Are you in?" answer, by the event's id, while
/// the screen shows one the server doesn't hold yet: the one just picked,
/// while it saves (Motion 5, as the RSVP), or the one put back when a save
/// failed. Null while the screen shows the answer `santaDetailProvider`
/// holds.
final santaAnswerProvider = NotifierProvider.autoDispose
    .family<SantaAnswerController, PickedSantaAnswer?, String>(
      SantaAnswerController.new,
    );

/// The event's Secret Santa as the screen shows it, by the event's id:
/// `santaDetailProvider`'s, with a picked answer that is still saving, or
/// was put back, in place, in "Are you in?" and in who's in so far.
final shownSantaProvider = Provider.autoDispose
    .family<AsyncValue<SantaDetail>, String>((ref, eventId) {
      final detail = ref.watch(santaDetailProvider(eventId));
      final picked = ref.watch(santaAnswerProvider(eventId));
      if (picked == null) return detail;
      return detail.whenData((value) => value.withAnswer(picked.answer));
    });

/// Picks and saves the signed-in person's answer to [eventId]'s Secret
/// Santa (`SantaRepository.answer`), as `EventAnswerController` does the
/// RSVP.
///
/// A pick shows at once and saves behind, each after the one before it,
/// so the last pick is the last saved. Once nothing is still saving and a
/// save landed, or one was refused because names were drawn meanwhile, the
/// Secret Santa is read again; when it lands, the screen shows it. A save
/// that fails, or runs past `LoadingTiming.giveUpAfter`, puts back the last
/// answer the server took.
class SantaAnswerController extends Notifier<PickedSantaAnswer?> {
  SantaAnswerController(this.eventId);

  final String eventId;

  /// The saves so far, one after another.
  Future<void> _queue = Future.value();

  /// How many picks are still saving, and the latest pick's number.
  int _saving = 0;
  int _turn = 0;

  /// The answer the server holds, as far as this screen knows: what to put
  /// back when a save fails.
  SantaAnswer? _held;

  /// Whether the Secret Santa should be read again once nothing is still
  /// saving: a save landed, or the server said names are drawn.
  bool _readAgain = false;

  @override
  PickedSantaAnswer? build() {
    // A fresh read, after a save or a pull down: show its answer, unless a
    // pick is still saving.
    ref.listen(santaDetailProvider(eventId), (_, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      if (_saving == 0) state = null;
    });
    return null;
  }

  /// The answer the screen shows now.
  SantaAnswer? get _shown {
    final picked = state;
    if (picked != null) return picked.answer;
    return ref.read(santaDetailProvider(eventId)).value?.myAnswer;
  }

  /// Shows [answer] as the signed-in person's at once, and saves it behind.
  ///
  /// Returns why it didn't save when it is the latest pick: the answer has
  /// gone back to the last one the server took, and the screen words the
  /// problem (alreadyDrawn: names were drawn meanwhile, and the Secret
  /// Santa is being read again). Otherwise null: it saved, or a later pick
  /// decides.
  Future<SantaProblem?> pick(SantaAnswer answer) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return SantaProblem.notFound;
    final santa = ref.read(santaRepositoryProvider);
    // The save and what follows it finish, even if the screen goes.
    final stay = ref.keepAlive();
    try {
      if (_saving == 0) _held = _shown;
      _saving++;
      final turn = ++_turn;
      state = PickedSantaAnswer(answer);
      final saving = _queue.then((_) => _send(santa, personId, answer));
      _queue = saving.then<void>((_) {}, onError: (Object _) {});
      SantaProblem? problem = SantaProblem.unreachable;
      try {
        problem = await saving;
      } finally {
        _saving--;
      }
      final saved = problem == null;
      if (saved) _held = answer;
      if (saved || problem == SantaProblem.alreadyDrawn) _readAgain = true;
      final latest = turn == _turn;
      if (latest && !saved) state = PickedSantaAnswer(_held);
      if (_saving == 0 && _readAgain) {
        _readAgain = false;
        ref.invalidate(santaDetailProvider(eventId));
      }
      return saved || !latest ? null : problem;
    } finally {
      stay.close();
    }
  }

  /// Null when it saved; otherwise why not.
  Future<SantaProblem?> _send(
    SantaRepository santa,
    String personId,
    SantaAnswer answer,
  ) async {
    try {
      await santa
          .answer(eventId, personId: personId, answer: answer)
          .timeout(LoadingTiming.giveUpAfter);
      return null;
    } on SantaFailure catch (failure) {
      return failure.problem;
    } on Exception {
      // Given up on: TimeoutException.
      return SantaProblem.unreachable;
    }
  }
}
