import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../money/money_words.dart';
import '../plus/pass/group_pass.dart';
import 'pass_shares_list.dart';
import 'pass_split_failure.dart';
import 'pass_split_form.dart';
import 'pass_split_heading.dart';
import 'pass_split_people.dart';
import 'pass_split_providers.dart';
import 'pass_split_total.dart';

/// The split screen under its top bar (V2PlusSplit): what Apple charged,
/// who is in, and the button pinned under them, "Split $24.99 among 7".
///
/// The tiles and the list of amounts crossfade in `durationFast`, and a new
/// count crossfades the button (Motion 70). With nobody but the buyer in
/// the button is off and says "Pick a friend to split with"
/// (V2PlusSplitOne). Pressed, it takes the loader; a split that lands gives
/// the success haptic and calls [onDone]. One that doesn't says so in a
/// problem toast with Retry over the button, and everything stays
/// (V2PlusSplitFailed). Offline, the offline banner opens at the top.
class PassSplitPage extends ConsumerStatefulWidget {
  const PassSplitPage({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.plan,
    required this.form,
    required this.onDone,
  });

  final String groupId;
  final String groupName;
  final PassPlan plan;
  final PassSplitForm form;
  final ValueChanged<PassSplitDone> onDone;

  @override
  ConsumerState<PassSplitPage> createState() => _PassSplitPageState();
}

class _PassSplitPageState extends ConsumerState<PassSplitPage> {
  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  PassSplitForm get _form => widget.form;

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  Future<void> _send() async {
    if (_form.saving || !_form.ready) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    final outcome = await _form.send(ref.read(passSplitRepositoryProvider));
    if (!mounted) return;
    switch (outcome) {
      case PassSplitDone():
        unawaited(HapticFeedback.mediumImpact());
        widget.onDone(outcome);
      case PassSplitNotDone(:final kind):
        if (kind == PassSplitFailureKind.memberGone) {
          ref.invalidate(crewGroupProvider(widget.groupId));
        }
        _toasts?.show(
          AppToastMessage.problem(switch (kind) {
            PassSplitFailureKind.closed ||
            PassSplitFailureKind.notFound => strings.passSplitClosed,
            PassSplitFailureKind.memberGone => strings.passSplitMemberGone,
            PassSplitFailureKind.sharePaid => strings.passSplitUndoPaid,
            _ => strings.passSplitFailed,
          }, onRetry: _send),
        );
      case PassSplitSkipped():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final online = ref.watch(isOnlineProvider).value ?? true;
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      content: ListenableBuilder(
        listenable: _form,
        builder: (context, _) => AbsorbPointer(
          key: _toastArea,
          absorbing: _form.saving,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Unfold(
                open: !online,
                child: const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.space3),
                  child: OfflineBanner.offline(),
                ),
              ),
              PassSplitTotal(
                groupName: widget.groupName,
                plan: widget.plan,
                amountCents: _form.totalCents,
              ),
              PassSplitHeading(form: _form),
              KeptSwitcher(
                duration: AppDurations.durationFast,
                switchInCurve: AppEasing.easeSettle,
                switchOutCurve: AppEasing.easeSettle,
                layoutBuilder: _fromTheTop,
                child: _form.listed
                    ? PassSharesList(
                        key: const ValueKey('amounts'),
                        form: _form,
                      )
                    : PassSplitPeople(
                        key: const ValueKey('tiles'),
                        form: _form,
                      ),
              ),
            ],
          ),
        ),
      ),
      action: ListenableBuilder(
        listenable: _form,
        builder: (context, _) => KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: AppEasing.easeSettle,
          switchOutCurve: AppEasing.easeSettle,
          child: AppButton(
            key: ValueKey(_form.count),
            label: _form.someoneElseIn
                ? strings.passSplitButton(
                    strings.amount(_form.totalCents),
                    _form.count,
                  )
                : strings.passSplitPickFriend,
            loadingLabel: strings.passSplitWorking,
            loading: _form.saving,
            onPressed: _form.ready ? _send : null,
          ),
        ),
      ),
    );
  }

  /// The tiles and the list both start under the heading, however tall each
  /// is.
  static Widget _fromTheTop(Widget? current, List<Widget> previous) => Stack(
    fit: StackFit.passthrough,
    alignment: AlignmentDirectional.topStart,
    children: [...previous, ?current],
  );
}
