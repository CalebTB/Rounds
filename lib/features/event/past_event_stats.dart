import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_providers.dart';
import '../money/money_words.dart';

/// A past event's stats (MvpEventPast): standard cards in a row of three,
/// `space-2` apart, each its figure in `title-2` over its label in
/// `footnote` and `text-muted`. How many went ("8 went") always; once its
/// costs have read and it has any (Sprint 10), what was spent ("$64
/// spent") and where the paying stands: "Settled", "all paid back", once
/// every share is paid, and until then what is still owed ("$16 still
/// owed"), which no board draws.
///
/// Each card is a third of the row wide, and grows past its third when its
/// words would break, at a large text size; what doesn't fit beside the
/// others goes under them. With no costs, or while they read or when they
/// can't, the went card stands alone at its third.
class PastEventStats extends ConsumerWidget {
  const PastEventStats({
    super.key,
    required this.eventId,
    required this.wentCount,
  });

  final String eventId;

  /// Everyone who went, guests included.
  final int wentCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final costs = ref.watch(eventCostsProvider(eventId)).value ?? const [];
    final spent = costs.fold(0, (sum, cost) => sum + cost.amountCents);
    final owed = costs.fold(0, (sum, cost) => sum + cost.unpaidCents);
    final stats = [
      (strings.pastEventWentCount(wentCount), strings.pastEventWent),
      if (costs.isNotEmpty) ...[
        (strings.amount(spent), strings.costsPastSpent),
        owed == 0
            ? (strings.costsSettled, strings.costsPastAllPaidBack)
            : (strings.amount(owed), strings.costsPastStillOwed),
      ],
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // One of three, `space-2` apart; a hair under, so three thirds
        // never add up past the row and wrap.
        final third =
            (constraints.maxWidth - AppSpacing.space2 * 2) / 3 -
            precisionErrorTolerance;
        return Wrap(
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space2,
          children: [
            for (final (figure, label) in stats)
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: third),
                child: _Stat(figure: figure, label: label),
              ),
          ],
        );
      },
    );
  }
}

/// One stat's card: [figure] over [label].
class _Stat extends StatelessWidget {
  const _Stat({required this.figure, required this.label});

  final String figure;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            OneWordFits(
              figure,
              style: AppTextStyles.title2.copyWith(color: c.text),
            ),
            Text(
              label,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
