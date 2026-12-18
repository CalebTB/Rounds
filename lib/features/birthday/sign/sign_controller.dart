import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../birthday_models.dart';
import '../birthday_providers.dart';
import '../birthday_repository.dart';

/// Signing one plan's card while its page shows.
@immutable
class SignState {
  const SignState({this.sending = false, this.landed = false});

  /// A note on its way, and the plan and notes read again after it.
  final bool sending;

  /// A note landed while the page showed: its button reads Signed
  /// (Motion 34) until the page closes.
  final bool landed;

  @override
  bool operator ==(Object other) =>
      other is SignState && other.sending == sending && other.landed == landed;

  @override
  int get hashCode => Object.hash(sending, landed);
}

/// Signing on one plan, by its id.
final signProvider = NotifierProvider.autoDispose
    .family<SignController, SignState, String>(SignController.new);

/// Signs [planId]'s card or changes your note
/// (`BirthdayRepository.sign`), then reads the plan and its notes again,
/// so the page shows what landed, and the plan's other screens (the Crew
/// tile, the plan page's Group card row, Home's card) read theirs again.
class SignController extends Notifier<SignState> {
  SignController(this.planId);

  final String planId;

  @override
  SignState build() => const SignState();

  /// Sends [words] for [plan]. Returns null once it landed, or the
  /// failure. A second press while one is on its way does nothing.
  Future<BirthdayFailure?> sign(BirthdayPlan plan, String words) async {
    if (state.sending) return null;
    state = SignState(sending: true, landed: state.landed);
    BirthdayFailure? failure;
    try {
      await ref.read(birthdayRepositoryProvider).sign(planId, words.trim());
    } on BirthdayFailure catch (error) {
      failure = error;
    }
    if (!ref.mounted) return failure;
    // A refusal means the page is out of date: the card went out, or the
    // plan closed. Read it again either way but when nothing reached the
    // server.
    if (failure?.problem != BirthdayProblem.unreachable) {
      await _readAgain(plan.groupId);
      if (!ref.mounted) return failure;
    }
    state = SignState(landed: state.landed || failure == null);
    return failure;
  }

  Future<void> _readAgain(String groupId) async {
    ref
      ..invalidate(birthdayPlanProvider(planId))
      ..invalidate(birthdayNotesProvider(planId))
      ..invalidate(openBirthdayPlansProvider(groupId))
      ..invalidate(homeBirthdaysProvider(groupId));
    try {
      await Future.wait([
        ref.read(birthdayPlanProvider(planId).future),
        ref.read(birthdayNotesProvider(planId).future),
      ]);
    } on BirthdayFailure {
      // The page shows the failed read itself.
    }
  }
}
