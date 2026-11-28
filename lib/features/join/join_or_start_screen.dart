import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'join_code_card.dart';
import 'join_or_start_button.dart';
import 'join_or_start_controller.dart';
import 'join_or_start_form.dart';
import 'join_try.dart';
import 'start_group_card.dart';

/// Join or start a group, step 2 of 2 (MvpGroup, MvpGroupBadCode,
/// MvpGroupNew): type an invite code, or name a new group. Outside the
/// tabs, with no tab bar.
///
/// Its back arrow shows only when Your profile is under it in the same
/// visit (`AppRoutes.joinAfterProfile`, decision 17), and returns to it:
/// Motion 10 in reverse, or the back swipe. A cold start opens on it with
/// nothing under it (`AppRoutes.join`): it is the only step left, so there
/// is no arrow, and the phone's own back leaves the app.
///
/// The main button is pinned above the bottom safe area, and above the
/// keyboard; the rest scrolls. A start or join that works tells the setup
/// gate, which fades the tabs in over this screen (Motion 23). One that
/// can't reach the server says so in a problem toast with Retry, keeping
/// what was typed.
class JoinOrStartScreen extends StatelessWidget {
  const JoinOrStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: ToastHost(child: _Steps()));
  }
}

/// The screen inside its toast host.
///
/// The toast has the whole screen's height to grow into at large text, so
/// it covers the button while it shows. Its Retry sends the try it names
/// again, and editing either field sends it away, since it was about what
/// was typed before.
class _Steps extends ConsumerWidget {
  const _Steps();

  /// The main button or a field's key ([from]), or a toast's Retry with
  /// the try it named ([again]).
  static Future<void> _submit(
    BuildContext context,
    WidgetRef ref, {
    JoinField? from,
    JoinTry? again,
  }) async {
    final toasts = ToastHost.of(context)..hide();
    final form = ref.read(joinOrStartProvider.notifier);
    final unreached = await (again == null
        ? form.submit(from: from)
        : form.send(again));
    if (unreached == null || !context.mounted) return;
    final strings = AppLocalizations.of(context);
    final name = unreached.groupName;
    toasts.show(
      AppToastMessage.problem(
        name == null ? strings.joinJoinFailed : strings.joinStartFailed(name),
        onRetry: () => _submit(context, ref, again: unreached),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      joinOrStartProvider.select((form) => (form.code, form.groupName)),
      (_, _) => ToastHost.of(context).hide(),
    );
    final strings = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    // This page's own place, not the router's: once a try works the router
    // is already at Home while this screen fades out (Motion 23).
    final overProfile =
        GoRouterState.of(context).matchedLocation ==
        AppRoutes.joinAfterProfile;
    return AppScreen(
      topBar: AppTopBar.steps(
        step: 2,
        total: 2,
        onBack: overProfile ? router.pop : null,
        backTo: overProfile ? strings.profileName : null,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // The button below takes the bottom safe area.
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: _Choices(
                onSubmitCode: () => _submit(context, ref, from: JoinField.code),
                onSubmitName: () =>
                    _submit(context, ref, from: JoinField.groupName),
              ),
            ),
          ),
          _ButtonBar(
            child: JoinOrStartButton(onPressed: () => _submit(context, ref)),
          ),
        ],
      ),
    );
  }
}

/// The heading, then the two cards `space-3` apart, at the board's
/// `space-6` side margins. Scrolls when the text is large or the keyboard
/// is up.
class _Choices extends StatelessWidget {
  const _Choices({required this.onSubmitCode, required this.onSubmitName});

  final VoidCallback onSubmitCode;
  final VoidCallback onSubmitName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space6,
        AppSpacing.space3,
        AppSpacing.space6,
        AppSpacing.space6,
      ),
      children: [
        _Width(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space3,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.space3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space2,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        strings.joinTitle,
                        style: AppTextStyles.title1.copyWith(color: c.text),
                      ),
                    ),
                    Text(
                      strings.joinNote,
                      style: AppTextStyles.body.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),
              JoinCodeCard(onSubmit: onSubmitCode),
              StartGroupCard(onSubmit: onSubmitName),
            ],
          ),
        ),
      ],
    );
  }
}

/// The main button's place: `space-6` from the sides as on the board, just
/// above the bottom safe area, and never flush with the screen's edge or
/// the keyboard.
class _ButtonBar extends StatelessWidget {
  const _ButtonBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space6,
          AppSpacing.space3,
          AppSpacing.space6,
          0,
        ),
        child: _Width(child: child),
      ),
    );
  }
}

/// At most `content-max` wide, in the middle.
class _Width extends StatelessWidget {
  const _Width({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
        child: child,
      ),
    );
  }
}
