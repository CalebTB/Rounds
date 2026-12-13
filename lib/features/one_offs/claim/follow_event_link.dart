import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/links/event_links.dart';
import '../../../core/links/link_providers.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/group_landing.dart';
import '../../../core/navigation/under_the_form.dart';
import '../../../core/theme/timing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../events/events_providers.dart';
import '../one_offs_providers.dart';
import 'pending_guest_claim.dart';

/// Opens a guest link tapped outside the app (Sprint 17):
/// `rounds://e/<CODE>?g=<token>` or `<domain>/e/<CODE>[?g=<token>]`.
///
/// With a token, the link is kept (`PendingGuestClaim`) and the app goes to
/// claim it: signed out, the router sends the person to sign in first, and
/// the claim waits through it, as a pending invite does.
///
/// Without one, an event the person can see opens inside the app: one of
/// their one-offs, or an event of a group they're in. Only an event's
/// host can read which event a code is for. Anything else opens the guest
/// web page in the phone's browser view inside the app: opened outside, a
/// page on the app's own domain would bounce straight back in. With no
/// domain set, a toast says the event couldn't open.
Future<void> followEventLink(Ref ref, GoRouter router, EventLinkTap tap) async {
  final token = tap.token;
  if (token != null) {
    await ref.read(pendingGuestClaimProvider.notifier).set(tap.code, token);
    router.go(AppRoutes.guestClaiming);
    return;
  }
  if (await _openInApp(ref, router, tap.code)) return;
  final page = EventLinks.webPage(tap.code);
  final opened =
      page != null && await ref.read(linkOpenerProvider).openInApp(page);
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (opened || context == null || !context.mounted) return;
  UnderTheForm.toasts(router)?.show(
    AppToastMessage.confirm(AppLocalizations.of(context).eventLinkCantOpen),
  );
}

/// Opens the event with [code] inside the app, when the signed-in person
/// can see it. False when they can't, or it can't be found out.
Future<bool> _openInApp(Ref ref, GoRouter router, String code) async {
  if (ref.read(currentPersonProvider) == null) return false;
  try {
    final eventId = await ref
        .read(oneOffsRepositoryProvider)
        .eventOfLink(code)
        .timeout(LoadingTiming.giveUpAfter);
    if (eventId == null) return false;
    final (mine, detail) = await (
      ref.read(oneOffsRepositoryProvider).myOneOffs(),
      ref.read(eventsRepositoryProvider).event(eventId),
    ).wait.timeout(LoadingTiming.giveUpAfter);
    if (mine.any((one) => one.eventId == eventId)) {
      selectOneOff(ref.read, eventId);
      router.go(AppRoutes.oneOffEvent);
      return true;
    }
    final groupId = detail.event.groupId;
    if (groupId == null) return false;
    final place = AppRoutes.eventOn(AppRoutes.events, eventId);
    selectGroup(ref.read, groupId, landOn: place);
    router.go(place);
    return true;
  } catch (_) {
    return false;
  }
}
