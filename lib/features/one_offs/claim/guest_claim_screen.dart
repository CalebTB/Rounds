import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/group_landing.dart';
import '../../../core/navigation/under_the_form.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'event_ticket.dart';
import 'guest_claim_controller.dart';
import 'guest_claim_words.dart';
import 'guest_join_question.dart';
import 'pending_guest_claim.dart';

/// "You're in" (V2GuestApp, Sprint 17): where a guest link opened in the
/// app with its guest token lands once the person is signed in. It reads
/// what the link is for, waiting quietly with the circles loader, and asks
/// "Join Maya's housewarming?" (`GuestJoinQuestion`). Join claims the
/// guest's row (`claim_guest`), then it says "You're in, Alex" and "Your
/// Going for Maya's housewarming came with you from the web page."; Not
/// now forgets the link and goes home. Open the event goes
/// inside the one-off, or, for an event of a group they're in, into that
/// group, on the event's page.
///
/// When the server can't be reached the error state offers Try again. A
/// bad link (RD055) goes home and a toast says the link didn't work.
class GuestClaimScreen extends ConsumerStatefulWidget {
  const GuestClaimScreen({super.key});

  @override
  ConsumerState<GuestClaimScreen> createState() => _GuestClaimScreenState();
}

class _GuestClaimScreenState extends ConsumerState<GuestClaimScreen> {
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(guestClaimProvider.notifier).open());
    });
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await ref.read(guestClaimProvider.notifier).retry();
    if (mounted) setState(() => _retrying = false);
  }

  /// Home, with a toast: once this page has finished coming in, so the
  /// tabs aren't brought back while they are still leaving.
  Future<void> _badLink() async {
    final router = GoRouter.of(context);
    final message = AppToastMessage.confirm(
      AppLocalizations.of(context).guestClaimBadLink,
    );
    final pending = ref.read(pendingGuestClaimProvider.notifier);
    await _arrived();
    if (!mounted) return;
    await pending.clear();
    router.go(AppRoutes.home);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => UnderTheForm.toasts(router)?.show(message),
    );
  }

  Future<void> _arrived() {
    final coming = ModalRoute.of(context)?.animation;
    if (coming == null || !coming.isAnimating) return Future.value();
    final done = Completer<void>();
    void settled(AnimationStatus status) {
      if (status.isAnimating) return;
      coming.removeStatusListener(settled);
      done.complete();
    }

    coming.addStatusListener(settled);
    return done.future;
  }

  /// Not now: the link is forgotten, and nothing was joined. It still works
  /// from the web page.
  void _notNow() {
    final router = GoRouter.of(context);
    unawaited(ref.read(pendingGuestClaimProvider.notifier).clear());
    router.go(AppRoutes.home);
  }

  /// Open the event: the link is forgotten, then the app switches into the
  /// one-off, or the group, on the event.
  void _open(GuestClaimed claimed) {
    final router = GoRouter.of(context);
    unawaited(ref.read(pendingGuestClaimProvider.notifier).clear());
    final groupId = claimed.groupId;
    if (groupId == null) {
      selectOneOff(ref.read, claimed.eventId);
      router.go(AppRoutes.oneOffEvent);
      return;
    }
    final place = AppRoutes.eventOn(AppRoutes.events, claimed.eventId);
    selectGroup(ref.read, groupId, landOn: place);
    router.go(place);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    ref.listen(guestClaimProvider, (_, now) {
      if (now.stage == GuestClaimStage.badLink) unawaited(_badLink());
    });
    // A second link opened while this page shows: ask about that one.
    ref.listen(pendingGuestClaimProvider, (_, now) {
      if (now != null) unawaited(ref.read(guestClaimProvider.notifier).open());
    });
    final state = ref.watch(guestClaimProvider);
    final link = state.link;
    final claimed = state.claimed;
    final Widget middle = switch (state.stage) {
      GuestClaimStage.unreachable => ErrorState(
        title: strings.guestClaimFailedTitle,
        message: strings.guestClaimFailedMessage,
        retrying: _retrying,
        onRetry: _retry,
      ),
      GuestClaimStage.asking when link != null => GuestJoinQuestion(
        link: link,
        onJoin: ref.read(guestClaimProvider.notifier).join,
        onNotNow: _notNow,
      ),
      GuestClaimStage.claimed when claimed != null => _YoureIn(
        claimed: claimed,
        onOpen: () => _open(claimed),
      ),
      _ => QuietStart(
        child: CirclesLoader(
          colors: MarkColors.on(c, c.bg),
          size: LoaderSize.launch,
        ),
      ),
    };
    return Scaffold(
      body: ColoredBox(
        color: c.bg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppTopBar.brand(),
              Expanded(child: AppCenteredBody(child: middle)),
            ],
          ),
        ),
      ),
    );
  }
}

/// V2GuestApp's middle: the one-off's ticket on `coral-tint` in an
/// `avatar-lg` square of `radius-lg`, "You're in, Alex" in `title-2`, the
/// line in `callout` and `text-muted`, and Open the event, `space-2`
/// apart, centred.
class _YoureIn extends StatelessWidget {
  const _YoureIn({required this.claimed, required this.onOpen});

  final GuestClaimed claimed;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          const EventTicket(),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: Semantics(
              header: true,
              child: Text(
                strings.guestClaimTitle(claimed.firstName),
                textAlign: TextAlign.center,
                style: AppTextStyles.title2.copyWith(color: c.text),
              ),
            ),
          ),
          Text(
            strings.guestClaimLine(claimed),
            textAlign: TextAlign.center,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: AppButton(
              label: strings.guestClaimOpen,
              size: AppButtonSize.medium,
              onPressed: onOpen,
            ),
          ),
        ],
      ),
    );
  }
}
