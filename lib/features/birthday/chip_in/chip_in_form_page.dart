import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../santa/models/wish_text.dart';
import 'chip_in_amount_field.dart';
import 'chip_in_call.dart';
import 'chip_in_form_screen.dart';
import 'chip_in_providers.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';
import 'data/chip_in_repository_provider.dart';

/// Start a chip-in's fields once the limits are read (V2BdayChipInNew):
/// The gift, "Link, if there is one" and Target, `space-3` apart, then the
/// line that says who organises it and who can't see it, in `footnote`
/// and `text-muted`; "Start the chip-in" pinned at the bottom, pressable
/// once there is a gift and a target above zero (Decided 3).
///
/// Changing it ([chipIn]), the fields start filled in, the button reads
/// Save, and Cancel the chip-in follows the line while nobody else has
/// marked paid; after that a line says it can't be cancelled (Decided 6).
///
/// A link has to be a web link, as a wish's does (`checkLink`): anything
/// else is said under its field when the button is tapped, and nothing is
/// written.
///
/// A write that doesn't go through says why in a problem toast with Retry,
/// above the button. A start refused because the plan already has a
/// chip-in closes the form, and the first one opens (Done when 1).
class ChipInFormPage extends ConsumerStatefulWidget {
  const ChipInFormPage({
    super.key,
    required this.planId,
    required this.personName,
    required this.giftMaxLength,
    required this.linkMaxLength,
    required this.amountMaxCents,
    this.chipIn,
  });

  final String planId;
  final String personName;
  final ChipIn? chipIn;

  /// `event_title_max_length`, `wish_link_url_max_length` (a gift's link is
  /// as long as a wish's) and `expense_amount_max_cents` (Decided 3).
  final int giftMaxLength;
  final int linkMaxLength;
  final int amountMaxCents;

  @override
  ConsumerState<ChipInFormPage> createState() => _ChipInFormPageState();
}

class _ChipInFormPageState extends ConsumerState<ChipInFormPage> {
  late final _gift = TextEditingController(text: widget.chipIn?.gift);
  late final _link = TextEditingController(text: widget.chipIn?.link);
  late final _target = ValueNotifier(widget.chipIn?.targetCents ?? 0);
  bool _working = false;
  String? _linkError;
  int _linkTries = 0;

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  late final Listenable _fields = Listenable.merge([_gift, _link, _target]);

  bool get _ready {
    if (_gift.text.trim().isEmpty || _target.value <= 0) return false;
    final chipIn = widget.chipIn;
    if (chipIn == null) return true;
    return _gift.text.trim() != chipIn.gift ||
        _link.text.trim() != (chipIn.link ?? '') ||
        _target.value != chipIn.targetCents;
  }

  @override
  void dispose() {
    _gift.dispose();
    _link.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_ready || _working) return;
    _toasts?.hide();
    final link = _link.text.trim();
    if (link.isNotEmpty && checkLink(link) is BadLink) {
      return setState(() {
        _linkError = AppLocalizations.of(context).santaLinkNotALink;
        _linkTries++;
      });
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _working = true);
    final repository = ref.read(chipInRepositoryProvider);
    final gift = _gift.text.trim();
    final chipIn = widget.chipIn;
    final problem = await chipInCall(
      () => chipIn == null
          ? repository.start(
              widget.planId,
              gift: gift,
              link: link,
              targetCents: _target.value,
            )
          : repository.change(
              chipIn.id,
              gift: gift,
              link: link,
              targetCents: _target.value,
            ),
    );
    if (!mounted) return;
    if (problem == null || problem == ChipInProblem.started) {
      ref.invalidate(chipInProvider(widget.planId));
      return Navigator.of(context).pop(
        problem == null ? ChipInFormEnd.saved : ChipInFormEnd.startedBefore,
      );
    }
    _refused(problem, _save);
  }

  Future<void> _cancelChipIn() async {
    final chipIn = widget.chipIn;
    if (chipIn == null || _working) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final strings = AppLocalizations.of(context);
    final repository = ref.read(chipInRepositoryProvider);
    final asked = await showAppConfirmSheet<({ChipInProblem? problem})>(
      context,
      title: strings.chipInCancelAskTitle,
      message: strings.chipInCancelAskMessage,
      confirmLabel: strings.chipInCancelChipIn,
      cancelLabel: strings.chipInCancelKeep,
      confirmTone: AppButtonTone.danger,
      workingLabel: strings.chipInCancelling,
      onConfirm: () async =>
          (problem: await chipInCall(() => repository.cancel(chipIn.id))),
    );
    if (!mounted || asked == null) return;
    final problem = asked.problem;
    if (problem == null) {
      ref.invalidate(chipInProvider(widget.planId));
      return Navigator.of(context).pop(ChipInFormEnd.cancelled);
    }
    _refused(problem, _cancelChipIn);
  }

  void _refused(ChipInProblem problem, VoidCallback retry) {
    setState(() => _working = false);
    final words = AppLocalizations.of(context).chipInProblemWords(problem);
    _toasts?.show(AppToastMessage.problem(words, onRetry: retry));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final chipIn = widget.chipIn;
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      content: AbsorbPointer(
        key: _toastArea,
        absorbing: _working,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space3,
          children: [
            AppTextField(
              label: strings.chipInGiftLabel,
              controller: _gift,
              autofocus: chipIn == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: widget.giftMaxLength,
            ),
            AppTextField(
              label: strings.chipInLinkLabel,
              controller: _link,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: widget.linkMaxLength,
              errorText: _linkError,
              errorCount: _linkTries,
              onChanged: (_) {
                if (_linkError != null) setState(() => _linkError = null);
              },
            ),
            ChipInAmountField(
              label: strings.chipInTargetLabel,
              cents: _target,
              maxCents: () => widget.amountMaxCents,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space1,
              ),
              child: Text(
                strings.chipInStartNote(AppConfig.appName, widget.personName),
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
            if (chipIn != null) _cancelPart(context, chipIn),
          ],
        ),
      ),
      action: ListenableBuilder(
        listenable: _fields,
        builder: (context, _) => AppButton(
          label: chipIn == null
              ? strings.chipInStartButton
              : strings.chipInSave,
          loading: _working,
          loadingLabel: chipIn == null
              ? strings.chipInStarting
              : strings.chipInSaving,
          onPressed: _ready ? _save : null,
        ),
      ),
    );
  }

  /// Cancel the chip-in, as a destructive row, while nobody else has marked
  /// paid; then the line that says why it can't be.
  Widget _cancelPart(BuildContext context, ChipIn chipIn) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      child: chipIn.othersPaid
          ? Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space1,
              ),
              child: Text(
                strings.chipInCantCancel,
                style: AppTextStyles.footnote.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            )
          : AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  destructive: true,
                  title: strings.chipInCancelChipIn,
                  onTap: _cancelChipIn,
                ),
              ],
            ),
    );
  }
}
