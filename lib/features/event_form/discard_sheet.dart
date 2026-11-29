import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before Cancel or Android's back throws away what was typed
/// (decision 22): "Discard this event?" on Create, "Discard your changes?"
/// on Edit ([isNew]), then what that means in a `callout` line in
/// `text-muted`, and `space-4` under it a `danger` Discard over a ghost
/// Keep editing, as the confirm sheets draw it (MvpEditCancel, Sprint 1's
/// sign-out sheet).
///
/// Completes with true for Discard; false for Keep editing or any other
/// way out of the sheet, which leaves the form as it was.
Future<bool> askToDiscard(BuildContext context, {required bool isNew}) async {
  final strings = AppLocalizations.of(context);
  final discard = await showAppSheet<bool>(
    context: context,
    title: isNew
        ? strings.eventFormDiscardTitle
        : strings.eventFormDiscardChangesTitle,
    builder: (_) => _DiscardBody(
      message: isNew
          ? strings.eventFormDiscardNote
          : strings.eventFormDiscardChangesNote,
    ),
  );
  return discard ?? false;
}

/// The sheet's line, then its two buttons.
class _DiscardBody extends StatelessWidget {
  const _DiscardBody({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Text(
          message,
          style: AppTextStyles.callout.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        _Buttons(strings: strings, navigator: navigator),
      ],
    );
  }
}

/// Discard over Keep editing, `space-2` apart.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.strings, required this.navigator});

  final AppLocalizations strings;
  final NavigatorState navigator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppButton(
          label: strings.eventFormDiscard,
          tone: AppButtonTone.danger,
          onPressed: () => navigator.pop(true),
        ),
        AppButton(
          label: strings.eventFormKeepEditing,
          size: AppButtonSize.medium,
          tone: AppButtonTone.ghost,
          onPressed: () => navigator.pop(false),
        ),
      ],
    );
  }
}
