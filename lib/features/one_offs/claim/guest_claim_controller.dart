import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/theme/timing.dart';
import '../../events/events_providers.dart';
import '../../events/rsvp_response.dart';
import '../../you/you_providers.dart';
import '../one_offs_failure.dart';
import '../one_offs_providers.dart';
import 'pending_guest_claim.dart';

/// A guest link claimed in the app (Sprint 17, V2GuestApp): what "You're
/// in" says and where Open the event lands.
@immutable
class GuestClaimed {
  const GuestClaimed({
    required this.eventId,
    required this.title,
    required this.firstName,
    required this.answer,
    required this.groupId,
  });

  final String eventId;
  final String title;

  /// The signed-in person's first name: "You're in, Alex".
  final String firstName;

  /// The answer that came with them from the web page, or null.
  final RsvpResponse? answer;

  /// The group to open it in, when they reach it as a member of its group;
  /// null when it is one of their one-offs.
  final String? groupId;
}

/// Where claiming the pending guest link stands.
enum GuestClaimStage { claiming, claimed, unreachable, badLink }

@immutable
class GuestClaimState {
  const GuestClaimState(this.stage, {this.claimed});

  final GuestClaimStage stage;
  final GuestClaimed? claimed;
}

/// The guest claiming place's state (Sprint 17): claims the pending guest
/// link (`claim_guest`), then reads what "You're in" says, the event, your
/// answer and your name, and whether it is a one-off of yours or an event
/// of a group you're in. Claiming again is a no-op on the server, so Try
/// again after a lost answer is safe.
///
/// A bad code or token (RD055) is [GuestClaimStage.badLink]; the screen
/// forgets the link as it goes home.
class GuestClaimController extends Notifier<GuestClaimState> {
  @override
  GuestClaimState build() => const GuestClaimState(GuestClaimStage.claiming);

  bool _sending = false;

  Future<void> claim() async {
    final link = ref.read(pendingGuestClaimProvider);
    final token = link?.token;
    final me = ref.read(currentPersonProvider)?.id;
    if (_sending || link == null || token == null || me == null) return;
    _sending = true;
    state = const GuestClaimState(GuestClaimStage.claiming);
    final oneOffs = ref.read(oneOffsRepositoryProvider);
    final events = ref.read(eventsRepositoryProvider);
    final you = ref.read(youRepositoryProvider);
    try {
      final eventId = await oneOffs
          .claimGuest(code: link.code, token: token)
          .timeout(LoadingTiming.giveUpAfter);
      final (mine, detail, people, profile) = await (
        oneOffs.myOneOffs(),
        events.event(eventId),
        oneOffs.eventPeople(eventId),
        you.profile(me),
      ).wait.timeout(LoadingTiming.giveUpAfter);
      final isOneOff = mine.any((one) => one.eventId == eventId);
      final answer = [
        for (final person in people)
          if (person.userId == me) person.answer,
      ].firstOrNull;
      if (!ref.mounted) return;
      state = GuestClaimState(
        GuestClaimStage.claimed,
        claimed: GuestClaimed(
          eventId: eventId,
          title: detail.event.title,
          firstName: profile.firstName,
          answer: answer ?? detail.answerOf(me),
          groupId: isOneOff ? null : detail.event.groupId,
        ),
      );
    } on OneOffsFailure catch (failure) {
      if (failure.problem == OneOffsProblem.guestNotFound) {
        if (ref.mounted) {
          state = const GuestClaimState(GuestClaimStage.badLink);
        }
      } else {
        _unreachable();
      }
    } catch (_) {
      _unreachable();
    } finally {
      _sending = false;
    }
  }

  void _unreachable() {
    if (ref.mounted) {
      state = const GuestClaimState(GuestClaimStage.unreachable);
    }
  }
}

/// The guest claiming place's state, fresh each time it opens.
final guestClaimProvider =
    NotifierProvider.autoDispose<GuestClaimController, GuestClaimState>(
      GuestClaimController.new,
    );
