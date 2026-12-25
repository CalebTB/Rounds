import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/setup/setup_stage.dart';
import '../../../core/theme/timing.dart';
import '../../invite/pending_invite.dart';
import '../my_one_offs.dart';
import '../one_offs_providers.dart';
import 'pending_guest_claim.dart';

/// The automatic claim of web answers (Sprint 18, Builds line 10): once
/// for each sign-in, every answer the person gave on a guest page and
/// kept there with this account's email becomes theirs
/// (`claim_web_answers`).
///
/// It never holds up a sign-in. It waits until the person is past Your
/// profile, since the server needs their profile, and runs while they
/// land: in the tabs, or on Pay links or Join or start a group when they
/// have no group yet. A failure is silent; the claim runs again at the
/// next sign-in, or the next time the app starts.
///
/// What comes over lands in the group selector. Someone with nowhere to
/// go yet, no group and no one-off, goes inside the first one-off that
/// came over, unless an invite or a guest link of theirs is waiting to be
/// used (those go first, and the claim waits for the tabs).
///
/// Its state is how many events came over and are still to be said in a
/// toast (`WebAnswersToast`), or null with nothing to say.
class WebAnswersClaim extends Notifier<int?> {
  /// Whose sign-in the claim has run for, so it runs once each.
  String? _ranFor;

  @override
  int? build() {
    final person = ref.watch(currentPersonProvider)?.id;
    if (person == null) {
      _ranFor = null;
      return null;
    }
    ref.listen(
      setupStageProvider,
      (_, stage) => unawaited(_claim(person, stage)),
      fireImmediately: true,
    );
    return null;
  }

  /// The toast has said it.
  void said() => state = null;

  Future<void> _claim(String person, SetupStage stage) async {
    if (_ranFor == person || !_canClaim(stage)) return;
    _ranFor = person;
    final List<String> claimed;
    try {
      claimed = await ref
          .read(oneOffsRepositoryProvider)
          .claimWebAnswers()
          .timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      // Silent: it runs again at the next sign-in.
      return;
    }
    if (claimed.isEmpty || !ref.mounted) return;
    if (ref.read(currentPersonProvider)?.id != person) return;
    ref.invalidate(myOneOffsProvider);
    if (ref.read(setupStageProvider) == SetupStage.needsGroup) {
      ref.read(setupGateProvider.notifier).oneOffSelected(claimed.first);
    }
    state = claimed.length;
  }

  /// Past Your profile, in the tabs or with no group yet. With no group,
  /// only while no invite or guest link waits: those are used first.
  bool _canClaim(SetupStage stage) => switch (stage) {
    SetupStage.ready => true,
    SetupStage.needsGroup =>
      ref.read(pendingInviteProvider) == null &&
          ref.read(pendingGuestClaimProvider) == null,
    _ => false,
  };
}

/// The automatic claim of web answers. The route gate keeps it listening
/// from the first sign-in on.
final webAnswersClaimProvider = NotifierProvider<WebAnswersClaim, int?>(
  WebAnswersClaim.new,
);
