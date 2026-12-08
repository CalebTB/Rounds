import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/group_landing.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'join_code_card.dart';
import 'join_or_start_button.dart';
import 'join_or_start_controller.dart';
import 'join_or_start_form.dart';
import 'join_try.dart';
import 'start_group_card.dart';

/// Join or start a group, step 3 of 3 (MvpGroup, MvpGroupBadCode,
/// MvpGroupNew): type an invite code, or name a new group. Outside the
/// tabs, with no tab bar.
///
/// Its back arrow shows only when Pay links and Your profile are under it
/// in the same visit (`AppRoutes.joinAfterProfile`, decision 17; Sprint
/// 10), and returns to Pay links:
/// Motion 10 in reverse, or the back swipe. A cold start opens on it with
/// nothing under it (`AppRoutes.join`): it is the only step left, so there
/// is no arrow, and the phone's own back leaves the app.
///
/// The main button is pinned above the bottom safe area, and above the
/// keyboard; the rest scrolls (`PinnedActionBody`). A start or join that
/// works tells the setup gate, which fades the tabs in over this screen
/// (Motion 23). One that can't reach the server says so in a problem toast
/// with Retry, above the button, keeping what was typed.
///
/// [JoinOrStartScreen.another] is Start or join another group (V2GroupAdd,
/// Sprint 16), risen over the tabs from the group selector: Cancel and
/// "Add a group" in place of the steps, its own heading, and a start or
/// join that works lands on the new group's Home, keeping the others.
class JoinOrStartScreen extends StatelessWidget {
  const JoinOrStartScreen({super.key}) : another = false;

  const JoinOrStartScreen.another({super.key}) : another = true;

  /// Whether it adds another group, over the tabs.
  final bool another;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: _Steps(another: another));
  }
}

/// The screen and its toasts.
///
/// A toast rises above the button, as on Your profile. Its Retry sends the
/// try it names again, and editing either field sends it away, since it
/// was about what was typed before.
class _Steps extends ConsumerStatefulWidget {
  const _Steps({required this.another});

  final bool another;

  @override
  ConsumerState<_Steps> createState() => _StepsState();
}

class _StepsState extends ConsumerState<_Steps> {
  /// Inside the body's toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  /// The main button or a field's key ([from]), or a toast's Retry with
  /// the try it named ([again]).
  Future<void> _submit({JoinField? from, JoinTry? again}) async {
    final toasts = _toasts?..hide();
    final form = ref.read(joinOrStartProvider.notifier);
    final landing = widget.another ? ref.read(groupLandingProvider) : null;
    final router = GoRouter.of(context);
    // The tabs under it switch to the group it enters, landing on Home.
    landing?.set(AppRoutes.home);
    final unreached = await (again == null
        ? form.submit(from: from)
        : form.send(again));
    // Unused when nothing was entered, or the group entered was the one
    // selected already: then nothing switched, and Home opens from here.
    final unswitched = landing?.take() != null;
    if (unswitched && form.entered != null) router.go(AppRoutes.home);
    if (unreached == null || !mounted) return;
    final strings = AppLocalizations.of(context);
    final name = unreached.groupName;
    toasts?.show(
      AppToastMessage.problem(
        name == null ? strings.joinJoinFailed : strings.joinStartFailed(name),
        onRetry: () => _submit(again: unreached),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      joinOrStartProvider.select((form) => (form.code, form.groupName)),
      (_, _) => _toasts?.hide(),
    );
    final strings = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    // This page's own place, not the router's: once a try works the router
    // is already at Home while this screen fades out (Motion 23).
    final overProfile =
        GoRouterState.of(context).matchedLocation == AppRoutes.joinAfterProfile;
    void cancel() => router.canPop() ? router.pop() : router.go(AppRoutes.home);
    return AppScreen(
      topBar: widget.another
          ? AppTopBar.form(title: strings.groupAddTitle, onCancel: cancel)
          : AppTopBar.steps(
              step: 3,
              total: 3,
              onBack: overProfile ? router.pop : null,
              backTo: overProfile ? strings.payLinksName : null,
            ),
      body: PinnedActionBody(
        content: _Choices(
          key: _toastArea,
          title: widget.another ? strings.groupAddHeading : strings.joinTitle,
          note: widget.another ? strings.groupAddNote : strings.joinNote,
          onSubmitCode: () => _submit(from: JoinField.code),
          onSubmitName: () => _submit(from: JoinField.groupName),
        ),
        action: JoinOrStartButton(onPressed: () => _submit()),
      ),
    );
  }
}

/// The heading, then the two cards `space-3` apart. The body gives it the
/// board's `space-6` side margins and scrolls it when the text is large or
/// the keyboard is up.
class _Choices extends StatelessWidget {
  const _Choices({
    super.key,
    required this.title,
    required this.note,
    required this.onSubmitCode,
    required this.onSubmitName,
  });

  final String title;
  final String note;
  final VoidCallback onSubmitCode;
  final VoidCallback onSubmitName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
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
                // "another" is wider than a small phone at the largest
                // text: it shrinks rather than break.
                child: WidestWordFits(
                  child: Text(
                    title,
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
              ),
              Text(
                note,
                style: AppTextStyles.body.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
        JoinCodeCard(onSubmit: onSubmitCode),
        StartGroupCard(onSubmit: onSubmitName),
      ],
    );
  }
}
