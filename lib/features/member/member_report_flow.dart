import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'member_block_controller.dart';
import 'member_confirm_sheet.dart';
import 'member_report_controller.dart';

/// Report, from a member's More menu (Caleb, Dec 1): asks first, in the
/// Block sheet's shape, "Report Alex?" with "The Rounds team will take a
/// look. Alex isn't told.", then sends it (`MemberReportController`). Once
/// it is sent, "Reported. Thanks for telling us." shows in [toasts]; when
/// it isn't, a problem toast says so, with Retry, which sends it again
/// without asking twice.
Future<void> askAndReportMember(
  BuildContext context, {
  required MemberPair pair,
  required String name,
  required ToastController? toasts,
}) async {
  // The app's own container and the words, which outlive the sheet.
  final container = ProviderScope.containerOf(context, listen: false);
  final strings = AppLocalizations.of(context);
  final report = await askToConfirmMemberAction(
    context,
    title: strings.memberReportTitle(name),
    message: strings.memberReportMessage(AppConfig.appName, name),
    confirmLabel: strings.memberReportAction(name),
  );
  if (!report) return;
  await _send(container, strings, pair, toasts);
}

Future<void> _send(
  ProviderContainer container,
  AppLocalizations strings,
  MemberPair pair,
  ToastController? toasts,
) async {
  final outcome = await container
      .read(memberReportProvider(pair).notifier)
      .report();
  switch (outcome) {
    case ReportOutcome.sent:
      toasts?.show(AppToastMessage.confirm(strings.memberReported));
    case ReportOutcome.failed:
      toasts?.show(
        AppToastMessage.problem(
          strings.memberReportFailed,
          onRetry: () => _send(container, strings, pair, toasts),
        ),
      );
    case ReportOutcome.skipped:
      break;
  }
}
