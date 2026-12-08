import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/pushes/push_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'inbox_controller.dart';
import 'inbox_item.dart';
import 'inbox_page.dart';
import 'inbox_skeleton.dart';

/// Notifications (MvpInbox, MvpInboxEmpty), pushed inside the Home tab by
/// the bell, keeping the tab bar. Back reads Home.
///
/// Opening it marks the list seen, which clears the bell's dot, and splits
/// it into New and Earlier by when it was seen before; there is no
/// mark-all-read (build notes, set 8). Every row opens what it is about,
/// the event or its Secret Santa, inside the Home tab, and so does a row's
/// Reply; a friend's birthday opens the Crew tab. A new cost opens its
/// Expense screen and a balance nudge Settle up with whoever nudged, both
/// inside the Home tab, and so does a row's Pay, which is off offline; a
/// balance marked paid opens the Money tab (Sprint 10). The list fills
/// from the server's rows, so it fills with pushes off.
///
/// One list for every group (V2Inbox, Sprint 16): each row's meta line
/// starts with its group's name, and a row about another group switches
/// to it, landing on what the row is about.
///
/// It reads the list (`inboxProvider`) and the group, for each person's
/// colour (`crewGroupProvider`). Its first load shows the skeleton after
/// the quiet wait, and a failed one, offline included, or one still
/// running after 10 seconds, the error state with Try again (`LoadView`).
/// Pull down to refresh: what shows stays while it does, and when that
/// fails, offline included, a toast says so. A push that arrives while it
/// shows reads the list again quietly.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final inbox = ref.watch(inboxProvider);
    final controller = ref.read(inboxProvider.notifier);
    final groupId = ref.watch(currentGroupIdProvider);
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final now = ref.watch(clockProvider).now();
    final zone = ref.watch(phoneTimeZoneProvider);
    // Loading counts as online (Sprint 9).
    final online = ref.watch(isOnlineProvider).value ?? true;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = inbox.failed || crewFailed;
    ref.listen(pushArrivalsProvider, (_, next) {
      if (next.hasValue) controller.refresh().ignore();
    });

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    // A birthday and a balance marked paid open their tab; the rest push
    // over the list. The
    // tabs keep their own stacks, so Home goes back to its root first, a
    // frame before the tab changes: coming back to Home finds Home, not
    // the list.
    void open(InboxItem item) {
      final target = item.target;
      // A row about another group switches to it, landing on what the row
      // is about (V2Inbox).
      final rowGroup = target.groupId;
      if (rowGroup != null &&
          selectGroup(ref.read, rowGroup, landOn: target.location)) {
        return;
      }
      if (target.opensTab) {
        final router = GoRouter.of(context)..go(AppRoutes.home);
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => router.go(target.location),
        );
      } else {
        unawaited(context.push(target.location));
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(parentTitle: strings.tabHome, onBack: back),
      body: LoadView(
        hasContent: inbox.view != null && (crew?.hasValue ?? false),
        failed: failed,
        // Once something failed, only its own retry counts as working.
        working: failed
            ? (inbox.failed && inbox.working) || (crewFailed && crew.isLoading)
            : inbox.working || (crew?.isLoading ?? false),
        onRefresh: () => Future.wait([
          controller.refresh(),
          if (groupId != null) ref.refresh(crewGroupProvider(groupId).future),
        ]),
        content: (context) => InboxPage(
          view: inbox.view!,
          crew: crew!.requireValue,
          now: now,
          zone: zone,
          onOpen: open,
          online: online,
        ),
        loading: (context) => const InboxSkeleton(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.inboxLoadFailedTitle,
                message: strings.inboxLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        // Whatever isn't here yet: what failed, or what ran too long.
        onRetry: () {
          if (inbox.view == null) controller.retry();
          if (groupId != null && !(crew?.hasValue ?? false)) {
            ref.invalidate(crewGroupProvider(groupId));
          }
        },
      ),
    );
  }
}
