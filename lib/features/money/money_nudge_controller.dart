import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import 'money_providers.dart';
import 'money_repository.dart';

/// The balance nudges sent while the app ran: those still on their way,
/// and those that landed, by the person's id. One for the whole app, so a
/// nudge sent from Home reads "Nudged today" on the Money tab, Owed to you
/// and the Expense screen too. Only the signed-in person's: whoever signs
/// in next on the phone starts with none.
@immutable
class MoneyNudges {
  const MoneyNudges({this.sending = const {}, this.sent = const {}});

  final Set<String> sending;
  final Set<String> sent;

  @override
  bool operator ==(Object other) =>
      other is MoneyNudges &&
      setEquals(other.sending, sending) &&
      setEquals(other.sent, sent);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(sending),
    Object.hashAllUnordered(sent),
  );
}

/// The balance nudges sent while the app ran.
final moneyNudgesProvider = NotifierProvider<MoneyNudgeController, MoneyNudges>(
  MoneyNudgeController.new,
);

/// Sends balance nudges, one tap each (`MoneyRepository.nudge`), and keeps
/// who is on their way and who landed. Whether someone was nudged before
/// the app started comes from `Balance.nudgedAt`; a screen shows "Nudged
/// today" when either says so.
class MoneyNudgeController extends Notifier<MoneyNudges> {
  @override
  MoneyNudges build() {
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return const MoneyNudges();
  }

  /// Nudges [personId]. Returns null once it landed, or why it didn't.
  ///
  /// Landed, or refused because they had one in the last 24 hours
  /// (nudgeTooSoon), their Nudge reads "Nudged today". Any other problem
  /// puts it back.
  Future<MoneyFailureKind?> send(String personId) async {
    if (state.sending.contains(personId) || state.sent.contains(personId)) {
      return null;
    }
    state = MoneyNudges(
      sending: {...state.sending, personId},
      sent: state.sent,
    );
    MoneyFailureKind? problem;
    try {
      await ref
          .read(moneyRepositoryProvider)
          .nudge(personId, moneyScopeNow(ref));
    } on MoneyFailure catch (failure) {
      problem = failure.kind;
    }
    if (!ref.mounted) return problem;
    final done = problem == null || problem == MoneyFailureKind.nudgeTooSoon;
    state = MoneyNudges(
      sending: {...state.sending}..remove(personId),
      sent: done ? {...state.sent, personId} : state.sent,
    );
    return problem;
  }
}
