import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_providers.dart';
import '../plus/pass/group_pass.dart';
import 'pass_split_form.dart';
import 'pass_split_page.dart';

/// What the split screen opens on: the charge, and who and what it starts
/// from.
@immutable
class PassSplitStart {
  const PassSplitStart({
    required this.groupId,
    required this.chargeId,
    required this.plan,
    required this.amountCents,
    this.personIds,
    this.amounts,
  });

  final String groupId;
  final String chargeId;
  final PassPlan plan;
  final int amountCents;

  /// Who starts in, as last time's people do on a renewal (Decided 33).
  /// Null for everyone.
  final Iterable<String>? personIds;

  /// The shares of the split being changed, by person. Null for a new one.
  final Map<String, int>? amounts;
}

/// Split the cost of a group's Rounds+ (V2PlusSplit): Cancel and "Split the
/// cost" in the top bar, then the page. `openPassSplit` raises it.
///
/// Who is in the group is usually on the phone already; while it is read
/// the skeleton shows, and when it can't be the error state with Try again.
///
/// [onDone] hears a split that landed, just before the screen closes;
/// [onUndone] that it closes with an old split taken back and no new one
/// made. While the split is being sent it doesn't close.
class PassSplitScreen extends ConsumerStatefulWidget {
  const PassSplitScreen({
    super.key,
    required this.start,
    required this.onDone,
    required this.onUndone,
  });

  final PassSplitStart start;
  final ValueChanged<PassSplitDone> onDone;
  final VoidCallback onUndone;

  @override
  ConsumerState<PassSplitScreen> createState() => _PassSplitScreenState();
}

class _PassSplitScreenState extends ConsumerState<PassSplitScreen> {
  PassSplitForm? _form;

  PassSplitStart get _start => widget.start;

  @override
  void dispose() {
    _form?.dispose();
    super.dispose();
  }

  /// Makes the form once who is in the group is known.
  PassSplitForm? _formFrom(String? me, CrewGroup? group) {
    if (_form != null) return _form;
    if (me == null || group == null) return null;
    return _form = PassSplitForm(
      chargeId: _start.chargeId,
      totalCents: _start.amountCents,
      buyerId: me,
      members: group.members,
      startIn: _start.personIds,
      startAmounts: _start.amounts,
    );
  }

  void _done(PassSplitDone done) {
    widget.onDone(done);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final crew = crewGroupProvider(_start.groupId);
    final me = ref.watch(currentPersonProvider.select((person) => person?.id));
    final group = ref.watch(crew);
    ref.listen(crew, (_, next) {
      final now = next.value;
      if (now != null) _form?.groupIsNow(now.members);
    });
    final form = _formFrom(me, group.value);
    final body = LoadView(
      hasContent: form != null,
      failed: form == null && group.hasError,
      working: group.isLoading,
      content: (context) => PassSplitPage(
        groupId: _start.groupId,
        groupName: group.requireValue.name,
        plan: _start.plan,
        form: form!,
        onDone: _done,
      ),
      loading: (_) => const Padding(
        padding: EdgeInsets.all(AppSpacing.space4),
        child: SkeletonList(rows: 4),
      ),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.passSplitLoadFailedTitle,
              message: strings.passSplitLoadFailedMessage,
              onRetry: onRetry,
              retrying: retrying,
            ),
          ),
      onRetry: () => ref.invalidate(crew),
    );
    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: strings.passSplitTitle,
          onCancel: () => Navigator.of(context).maybePop(),
        ),
        body: form == null
            ? body
            : ListenableBuilder(
                listenable: form,
                child: body,
                builder: (context, child) => PopScope(
                  canPop: !form.saving,
                  onPopInvokedWithResult: (popped, _) {
                    if (popped && form.undone) widget.onUndone();
                  },
                  child: child!,
                ),
              ),
      ),
    );
  }
}
