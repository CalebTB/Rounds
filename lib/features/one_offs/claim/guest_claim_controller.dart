import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/links/event_links.dart';
import '../../../core/theme/timing.dart';
import '../../events/events_providers.dart';
import '../../events/rsvp_response.dart';
import '../../you/you_providers.dart';
import '../one_offs_failure.dart';
import '../one_offs_providers.dart';
import 'guest_link.dart';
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

/// Where the pending guest link stands: being read, asking whether to
/// join, being claimed, claimed, or not working.
enum GuestClaimStage {
  reading,
  asking,
  claiming,
  claimed,
  unreachable,
  badLink,
}

@immutable
class GuestClaimState {
  const GuestClaimState(this.stage, {this.link, this.claimed});

  final GuestClaimStage stage;

  /// What the question says, while asking.
  final GuestLink? link;
  final GuestClaimed? claimed;
}

/// The guest claiming place's state (Sprint 17). [open] reads what the
/// pending guest link is for and asks: anyone can send a link, so nothing
/// is joined until the person says so. [join] then claims it
/// (`claim_guest`) and reads what "You're in" says, the event, your answer
/// and your name, and whether it is a one-off of yours or an event of a
/// group you're in. Claiming again is a no-op on the server, so [retry]
/// after a lost answer is safe.
///
/// A link with no unclaimed guest has nothing to join, so it isn't asked
/// about: claiming it opens an event the person is already on, or is
/// refused. A bad code or token (RD055) is [GuestClaimStage.badLink]; the
/// screen forgets the link as it goes home.
class GuestClaimController extends Notifier<GuestClaimState> {
  @override
  GuestClaimState build() => const GuestClaimState(GuestClaimStage.reading);

  bool _busy = false;

  /// The link the person agreed to join, and no other: a second link opened
  /// meanwhile is asked about on its own.
  EventLinkTap? _agreed;

  /// The link the question on screen is about.
  EventLinkTap? _askedAbout;

  /// Reads the pending link, then asks about it.
  Future<void> open() async {
    final link = ref.read(pendingGuestClaimProvider);
    final token = link?.token;
    if (_busy || link == null || token == null) return;
    if (ref.read(currentPersonProvider) == null) return;
    _busy = true;
    _agreed = null;
    _askedAbout = null;
    state = const GuestClaimState(GuestClaimStage.reading);
    GuestLink? found;
    try {
      found = await ref
          .read(oneOffsRepositoryProvider)
          .guestLink(code: link.code, token: token)
          .timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      _unreachable();
    } finally {
      _busy = false;
    }
    if (!ref.mounted) return;
    // Another link was opened while this one was read: ask about that one.
    final now = ref.read(pendingGuestClaimProvider);
    if (now != null && now != link) return open();
    if (found == null) return;
    if (found.status == GuestLinkStatus.unknown) {
      state = const GuestClaimState(GuestClaimStage.badLink);
    } else if (found.status == GuestLinkStatus.live && !found.unclaimed) {
      await _claim(link);
    } else {
      _askedAbout = link;
      state = GuestClaimState(GuestClaimStage.asking, link: found);
    }
  }

  /// The person said yes to the question on screen.
  Future<void> join() async {
    final link = _askedAbout;
    if (link == null) return;
    _agreed = link;
    await _claim(link);
  }

  /// Try again: the claim, once they said yes, or else the reading.
  Future<void> retry() {
    final link = _agreed;
    return link == null ? open() : _claim(link);
  }

  Future<void> _claim(EventLinkTap link) async {
    final token = link.token;
    final me = ref.read(currentPersonProvider)?.id;
    if (_busy || token == null || me == null) return;
    _busy = true;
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
      _busy = false;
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
