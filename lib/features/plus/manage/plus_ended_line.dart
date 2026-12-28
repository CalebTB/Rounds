import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'pass_days.dart';
import 'plus_yellow_line.dart';

/// Group settings once the group's Rounds+ has ended
/// (V2PlusManageLapsed), where its row was: "Rounds+ ended on Nov 15",
/// that nothing was deleted, and Renew. The day has its year once that
/// isn't this year.
class PlusEndedLine extends ConsumerWidget {
  const PlusEndedLine({
    super.key,
    required this.endedAt,
    required this.onRenew,
  });

  /// Null reads "Rounds+ ended".
  final DateTime? endedAt;
  final VoidCallback onRenew;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final ended = endedAt;
    return PlusYellowLine(
      title: ended == null
          ? strings.plusPassEnded
          : strings.plusPassEndedOn(PassDays.of(context, ref).past(ended)),
      detail: strings.plusPassEndedKept,
      action: strings.plusPassRenew,
      onAction: onRenew,
    );
  }
}
