import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens "Answered an invite on the web?" from Your profile (Sprint 18),
/// and once its code has checked out, says in [context]'s toasts how many
/// events came over, or that none use that email.
Future<void> openWebAnswers(BuildContext context) async {
  final count = await context.push<int>(AppRoutes.webAnswers);
  if (count == null || !context.mounted) return;
  final strings = AppLocalizations.of(context);
  ToastHost.maybeOf(context)?.show(
    AppToastMessage.confirm(
      count == 0
          ? strings.webAnswersNoneFound
          : strings.webAnswersCameOver(count),
    ),
  );
}
