import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/theme/theme.dart';
import '../data/santa_failure.dart';
import '../data/santa_repository.dart';
import '../models/santa_detail.dart';
import '../models/santa_pair.dart';
import '../models/wish_list.dart';
import 'santa_providers.dart';

/// A change to a Secret Santa that is on its way to the server.
enum SantaWork { savingWish, settingGiftLimit, changingPairs, drawing }

/// What is saving on [eventId]'s Secret Santa now, by the event's id, or
/// null when nothing is: what a button shows its loader from.
final santaControllerProvider = NotifierProvider.autoDispose
    .family<SantaController, SantaWork?, String>(SantaController.new);

/// Everything the Secret Santa screen changes but the answer
/// (`SantaAnswerController`): the wish list, and the host's gift limit,
/// pairs and draw. Also its pull down.
///
/// Each change returns null when it saved, or the problem to word. None of
/// them is shown before it saves. After one saves, or the server says the
/// Secret Santa has moved on (drawn, switched off, gone), the Secret Santa
/// is read again. A change that runs past `LoadingTiming.giveUpAfter` is
/// unreachable.
class SantaController extends Notifier<SantaWork?> {
  SantaController(this.eventId);

  final String eventId;

  @override
  SantaWork? build() => null;

  /// Reads the Secret Santa again: the pull down. Throws a `SantaFailure`
  /// when it fails, while `santaDetailProvider` keeps what was on screen.
  Future<SantaDetail> refresh() =>
      ref.refresh(santaDetailProvider(eventId).future);

  /// Saves the signed-in person's wish list whole. Before and after the
  /// draw.
  Future<SantaProblem?> saveWish(WishList wish) {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return Future.value(SantaProblem.notFound);
    return _run(
      SantaWork.savingWish,
      (santa) => santa.saveWish(eventId, personId: personId, wish: wish),
    );
  }

  /// Sets the gift limit to [dollars], or clears it for null. The host,
  /// before the draw.
  Future<SantaProblem?> setGiftLimit(int? dollars) => _run(
    SantaWork.settingGiftLimit,
    (santa) => santa.setGiftLimit(eventId, dollars: dollars),
  );

  /// Adds a pair who can't draw each other. The host, before the draw.
  Future<SantaProblem?> addPair(SantaPair pair) =>
      _run(SantaWork.changingPairs, (santa) => santa.addPair(eventId, pair));

  /// Removes a pair. The host, before the draw.
  Future<SantaProblem?> removePair(SantaPair pair) =>
      _run(SantaWork.changingPairs, (santa) => santa.removePair(eventId, pair));

  /// Draws names. The host, once. Its outcome ends Motion 24: null, drawn;
  /// tooFew; impossible, so the host removes a pair; or another problem.
  Future<SantaProblem?> draw() =>
      _run(SantaWork.drawing, (santa) => santa.draw(eventId));

  Future<SantaProblem?> _run(
    SantaWork work,
    Future<void> Function(SantaRepository santa) change,
  ) async {
    final santa = ref.read(santaRepositoryProvider);
    // The change and what follows it finish, even if the screen goes.
    final stay = ref.keepAlive();
    state = work;
    try {
      final problem = await _send(() => change(santa));
      if (problem == null || _movedOn.contains(problem)) {
        ref.invalidate(santaDetailProvider(eventId));
      }
      return problem;
    } finally {
      if (state == work) state = null;
      stay.close();
    }
  }

  /// The problems that say the Secret Santa on screen is out of date.
  static const _movedOn = {
    SantaProblem.alreadyDrawn,
    SantaProblem.off,
    SantaProblem.notFound,
    SantaProblem.refused,
    SantaProblem.notInGroup,
  };

  static Future<SantaProblem?> _send(Future<void> Function() change) async {
    try {
      await change().timeout(LoadingTiming.giveUpAfter);
      return null;
    } on SantaFailure catch (failure) {
      return failure.problem;
    } on TimeoutException {
      return SantaProblem.unreachable;
    }
  }
}
