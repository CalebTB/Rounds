import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../invite/pending_invite.dart';
import 'birthday_fields.dart';
import 'profile_form.dart';
import 'profile_form_view.dart';
import 'profile_providers.dart';

/// Your profile, step 1 of 3 (MvpProfile): what friends call you, and your
/// birthday's month and day, the year optional. Outside the tabs, with no
/// tab bar and no back arrow: it is the first step.
///
/// Continue is pinned under the form (`PinnedActionBody`). It checks the
/// form, saves it through the profile repository, tells the setup gate,
/// and pushes Pay links over it (Motion 10; Sprint 10). A save that fails
/// says so in a problem toast with Retry, above Continue, and everything
/// typed stays.
///
/// Reached from an invite (MvpInviteProfile, Sprint 13), while an invite
/// is pending: the same screen with no step dots, and Continue pushes
/// nothing. The gate moves the person on to the joining place: friends
/// from an invite skip Pay links (decided in Sprint 10).
class YourProfileScreen extends ConsumerStatefulWidget {
  const YourProfileScreen({super.key});

  @override
  ConsumerState<YourProfileScreen> createState() => _YourProfileScreenState();
}

class _YourProfileScreenState extends ConsumerState<YourProfileScreen> {
  late final ProfileForm _form;
  final _nameFocus = FocusNode();
  final _dayFocus = FocusNode();
  final _yearFocus = FocusNode();
  final _nameKey = GlobalKey();
  final _birthdayKey = GlobalKey<BirthdayFieldsState>();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  @override
  void initState() {
    super.initState();
    _form = ProfileForm(
      profiles: ref.read(profileRepositoryProvider),
      personId: () => ref.read(currentPersonProvider)?.id,
      nameLimit: () => ref.read(nameLimitsProvider).value?.firstName,
      clock: ref.read(clockProvider),
    );
    _whenLeft(_nameFocus, _form.nameLeft);
    _whenLeft(_dayFocus, _form.dayLeft);
    _whenLeft(_yearFocus, _form.yearLeft);
  }

  void _whenLeft(FocusNode node, VoidCallback left) =>
      node.addListener(() => node.hasFocus ? null : left());

  @override
  void dispose() {
    _nameFocus.dispose();
    _dayFocus.dispose();
    _yearFocus.dispose();
    _form.dispose();
    super.dispose();
  }

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  /// The first name's next key: on iPhone the date wheel at Month, on
  /// Android the month list, then the day.
  Future<void> _toMonth() async {
    _nameFocus.unfocus();
    await _birthdayKey.currentState?.openMonth();
  }

  Future<void> _continue() async {
    _toasts?.hide();
    final draft = _form.check();
    if (draft == null) return _showFirstProblem();
    FocusManager.instance.primaryFocus?.unfocus();
    // Read before the save: the gate may clear the invite once it hears.
    final fromInvite = ref.read(pendingInviteProvider) != null;
    final outcome = await _form.save(draft);
    if (!mounted) return;
    switch (outcome) {
      case ContinueOutcome.saved:
        ref.read(setupGateProvider.notifier).profileSaved();
        if (!fromInvite) context.go(AppRoutes.payLinksAfterProfile);
      case ContinueOutcome.unreachable:
        _toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).profileSaveFailed,
            onRetry: _continue,
          ),
        );
      case ContinueOutcome.nameRefused:
        _showFirstProblem();
      case ContinueOutcome.incomplete:
      case ContinueOutcome.busy:
        break;
    }
  }

  /// Brings the first part that is wrong into view: the name near the
  /// top, or the birthday and its line above Continue. It waits for the
  /// next frame, so it measures the error lines the check just put up.
  void _showFirstProblem() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) _scrollToFirstProblem();
      })
      ..ensureVisualUpdate();
  }

  void _scrollToFirstProblem() {
    final name = _form.nameProblem != null;
    final part = (name ? _nameKey : _birthdayKey).currentContext;
    if (part == null) return;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    Scrollable.ensureVisible(
      part,
      duration: plan.moves ? plan.duration : Duration.zero,
      curve: plan.curve,
      alignmentPolicy: name
          ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
          : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds once the name limit arrives, so the field stops at it.
    ref.watch(nameLimitsProvider);
    final fromInvite = ref.watch(pendingInviteProvider) != null;
    return Scaffold(
      body: AppScreen(
        topBar: fromInvite
            ? const _BareTopBar()
            : const AppTopBar.steps(step: 1, total: 3),
        // Only what reads the form listens to it, so a turn of the date
        // wheel redraws the birthday, not the whole page under the wheel.
        body: PinnedActionBody(
          // Inside the body's toast host, so toasts rise above Continue.
          content: ListenableBuilder(
            listenable: _form,
            builder: (context, form) => AbsorbPointer(
              key: _toastArea,
              absorbing: _form.saving,
              child: form,
            ),
            // On iPhone the date wheel takes the keyboard's place: the
            // form makes room for it and scrolls the birthday above it.
            child: WheelRoom(
              child: ProfileFormView(
                form: _form,
                nameFocus: _nameFocus,
                dayFocus: _dayFocus,
                yearFocus: _yearFocus,
                nameKey: _nameKey,
                birthdayKey: _birthdayKey,
                onNameNext: _toMonth,
                onDone: _continue,
              ),
            ),
          ),
          // While the profile saves it shows the loader and "Saving",
          // and ignores taps.
          action: ListenableBuilder(
            listenable: _form,
            builder: (context, _) => AppButton(
              label: AppLocalizations.of(context).profileContinue,
              loadingLabel: AppLocalizations.of(context).profileSaving,
              loading: _form.saving,
              onPressed: _continue,
            ),
          ),
        ),
      ),
    );
  }
}

/// MvpInviteProfile's top bar: the bar's room, on `bg`, with nothing in it.
class _BareTopBar extends StatelessWidget {
  const _BareTopBar();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.bg,
    child: SafeArea(
      bottom: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.topBar),
        child: const SizedBox.shrink(),
      ),
    ),
  );
}
