import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import 'chip_in_form_screen.dart';
import 'chip_in_motion.dart';
import 'chip_in_providers.dart';
import 'chip_in_route.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';

/// The birthday plan's Gift chip-in row (V2BdayPlan, V2BdayPlanAfter;
/// Builds 1 and 7): a `surface` section with the `outline` edge
/// (`radius-md`, `space-4` inside), the gift on a `bg` `avatar-sm` square
/// with `radius-xs` corners, `space-3` before "Gift chip-in" in `headline`
/// over its line in `footnote` and `text-muted`, the chip-in's bar
/// `space-2` under that, and the chevron in `text-subtle` at the end.
///
/// Its line reads "Start a chip-in" until someone does, and a tap opens
/// Start a chip-in; then "Stand mixer · $140 of $220 · Jordan's
/// organising", and a tap opens the chip-in in the tab the plan is in
/// (Motion 10). The same before and after the day. A read that failed
/// says so, and a tap reads it again. It is read again with the plan.
class ChipInRow extends ConsumerWidget {
  const ChipInRow({super.key, required this.plan});

  final BirthdayPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    ref.listen(
      birthdayPlanProvider(plan.id),
      (_, _) => ref.invalidate(chipInProvider(plan.id)),
    );
    final read = ref.watch(chipInProvider(plan.id));
    final chipIn = read.value;
    final failed = read.hasError && !read.hasValue;
    final line = failed
        ? strings.chipInRowFailed
        : !read.hasValue
        ? ''
        : chipIn == null
        ? strings.chipInRowStart
        : strings.chipInRowLineOf(chipIn);

    void open() {
      if (failed) return ref.invalidate(chipInProvider(plan.id));
      if (!read.hasValue) return;
      final root = EventTab.of(context).root;
      if (chipIn != null) {
        unawaited(context.push(chipInLocation(root, plan.id)));
      } else {
        unawaited(startChipIn(context, plan: plan, tabRoot: root));
      }
    }

    return AppCard(
      kind: AppCardKind.section,
      onTap: open,
      semanticLabel: strings.chipInRowLabel(line),
      child: ExcludeSemantics(
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(AppRadii.radiusXs),
              ),
              child: SizedBox(
                width: AppSizes.avatarSm,
                height: AppSizes.avatarSm,
                child: Center(
                  child: AppIcon(
                    AppIcons.gift,
                    size: AppSizes.iconSm,
                    color: c.text,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.chipInRowTitle,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                  Text(
                    line,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                  if (chipIn != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space2),
                      child: ChipInBar(share: chipInShare(chipIn)),
                    ),
                ],
              ),
            ),
            AppIcon(
              AppIcons.chevronForward,
              size: AppSizes.iconSm,
              color: c.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// How much of [chipIn]'s target is in, from 0 to 1: full once it is
/// reached or passed (Decided 5).
double chipInShare(ChipIn chipIn) =>
    (chipIn.paidCents / chipIn.targetCents).clamp(0, 1).toDouble();
