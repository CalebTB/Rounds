import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'pay_links_fields.dart';
import 'pay_links_form.dart';

/// How the pay links sheet was answered.
enum PayLinksAnswer {
  /// "Save and add expense": save what is typed, then add the cost.
  save,

  /// "Not now": add the cost without saving any.
  notNow,
}

/// Asks for the signed-in person's pay links before their first cost
/// (MvpExpensePayLinks): "How do friends pay you back?", its line, the
/// three fields, then "Save and add expense" over a ghost "Not now", as the
/// board draws them. It rises over Add expense (Motion 10), with the close
/// button every sheet has, which the board leaves off.
///
/// The fields fill [form], so what is typed stays if the sheet is closed
/// or the save fails, and shows again the next time. Completes with the
/// answer, or null when it was closed some other way: then nothing is
/// added and the person is asked again at the next Add expense.
Future<PayLinksAnswer?> askForPayLinks(
  BuildContext context,
  PayLinksForm form,
) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<PayLinksAnswer>(
    context: context,
    title: strings.payLinksTitle,
    subtitle: strings.payLinksSheetNote,
    builder: (_) => _PayLinksSheetBody(form: form),
  );
}

class _PayLinksSheetBody extends StatelessWidget {
  const _PayLinksSheetBody({required this.form});

  final PayLinksForm form;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    void save() => navigator.pop(PayLinksAnswer.save);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        PayLinksFields(form: form, onDone: save),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(label: strings.payLinksSheetSave, onPressed: save),
            AppButton(
              label: strings.payLinksSheetNotNow,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => navigator.pop(PayLinksAnswer.notNow),
            ),
          ],
        ),
      ],
    );
  }
}
