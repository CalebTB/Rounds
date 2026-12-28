import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../button/app_button.dart';
import '../button/button_tone.dart';
import 'app_sheet_route.dart';

/// Asks before something is done, in the shape every ask-first sheet has
/// (Sheet README; MvpSettingsSignOut, MvpSettingsDelete, MvpMemberBlock):
/// the [title] in the header, [message] in `callout` and `text-muted`,
/// then `space-4` under it the [confirmLabel] button in [confirmTone] over
/// a ghost [cancelLabel], `space-2` apart. Like every sheet it has the
/// close button, which the boards leave off.
///
/// [notice] goes between the words and the buttons: Delete account's "Apple
/// keeps charging you" (plus-1 Part D). It keeps its own space to the
/// buttons, so one that shows nothing changes nothing.
///
/// The confirm button runs [onConfirm]. With a [workingLabel] the button
/// loads while it runs ("Deleting account"), and the sheet can't be closed
/// by Cancel, its close button, the scrim or back; the sheet closes once it
/// finishes. Completes with what [onConfirm] gave, null for Cancel or any
/// other way out, and throws what [onConfirm] threw, after the sheet
/// closed. Once [onConfirm] has started its answer is what completes, even
/// if the sheet was dragged away meanwhile.
///
/// When [stayOpen] says so of [onConfirm]'s answer the sheet doesn't close:
/// the button is ready again, as if it hadn't been pressed, and closing the
/// sheet then completes with null. Delete account keeps its sheet when
/// Apple's own sheet over it was closed (Sprint 15).
Future<T?> showAppConfirmSheet<T>(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  required Future<T> Function() onConfirm,
  AppButtonTone confirmTone = AppButtonTone.primary,
  String? workingLabel,
  bool Function(T answer)? stayOpen,
  Widget? notice,
}) async {
  final started = _Started<T>();
  await showAppSheet<void>(
    context: context,
    title: title,
    builder: (_) => _ConfirmBody<T>(
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      confirmTone: confirmTone,
      workingLabel: workingLabel,
      notice: notice,
      onConfirm: () => started.work = onConfirm(),
      stayOpen: stayOpen == null
          ? null
          : (answer) {
              final stays = stayOpen(answer);
              if (stays) started.work = null;
              return stays;
            },
    ),
  );
  final work = started.work;
  return work == null ? null : await work;
}

class _Started<T> {
  Future<T>? work;
}

class _ConfirmBody<T> extends StatefulWidget {
  const _ConfirmBody({
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.confirmTone,
    required this.workingLabel,
    required this.onConfirm,
    required this.stayOpen,
    required this.notice,
  });

  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final AppButtonTone confirmTone;
  final String? workingLabel;
  final Future<T> Function() onConfirm;
  final bool Function(T answer)? stayOpen;
  final Widget? notice;

  @override
  State<_ConfirmBody<T>> createState() => _ConfirmBodyState<T>();
}

class _ConfirmBodyState<T> extends State<_ConfirmBody<T>> {
  bool _working = false;

  Future<void> _confirm() async {
    final work = widget.onConfirm();
    if (widget.workingLabel != null) setState(() => _working = true);
    try {
      final answer = await work;
      if (mounted && (widget.stayOpen?.call(answer) ?? false)) {
        setState(() => _working = false);
        return;
      }
    } catch (_) {
      // The caller hears it from showAppConfirmSheet.
    }
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_working,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          Text(
            widget.message,
            style: AppTextStyles.callout.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?widget.notice,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  AppButton(
                    label: widget.confirmLabel,
                    tone: widget.confirmTone,
                    loading: _working,
                    loadingLabel: widget.workingLabel,
                    onPressed: _working ? null : _confirm,
                  ),
                  AppButton(
                    label: widget.cancelLabel,
                    size: AppButtonSize.medium,
                    tone: AppButtonTone.ghost,
                    onPressed: _working
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
