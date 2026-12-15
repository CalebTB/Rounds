import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'waiting_providers.dart';

/// How many [eventId]'s host is waiting on, for Who's coming's "Waiting on
/// 4": null while it is read, when it couldn't be, or when nobody is
/// waiting, so the button shows only while someone is.
int? waitingCount(WidgetRef ref, String eventId) {
  final count = ref.watch(eventWaitingProvider(eventId)).value?.peopleCount;
  return count == null || count == 0 ? null : count;
}

/// The host's way into Who hasn't (V2NudgeEvent, nudges-1, Build 1): a
/// `fill` pill at least `button-sm` tall, "Waiting on 4" in `label` with a
/// chevron at its end, `space-4` in at the start and `space-2` at the
/// end. It pushes Who hasn't inside the tab at [tabRoot] (Motion 10).
///
/// Its target is at least `tap-min` (`TapSlop`), so it stays easy to hit
/// though it is drawn smaller.
class WaitingButton extends StatelessWidget {
  const WaitingButton({
    super.key,
    required this.eventId,
    required this.count,
    required this.tabRoot,
  });

  final String eventId;
  final int count;
  final String tabRoot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = AppLocalizations.of(context).waitingButton(count);
    return TapSlop(
      child: Pressable(
        onTap: () =>
            unawaited(context.push(AppRoutes.waitingOn(tabRoot, eventId))),
        semanticLabel: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.fill,
            borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.space4,
                end: AppSpacing.space2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  // A new count crossfades over the last (Motion 13 tile
                  // 6); words never change size.
                  Flexible(
                    child: KeptSwitcher(
                      duration: AppDurations.durationFast,
                      switchInCurve: MotionPlan.fade.curve,
                      switchOutCurve: MotionPlan.fade.curve,
                      child: Text(
                        label,
                        key: ValueKey(count),
                        style: AppTextStyles.label.copyWith(color: c.text),
                      ),
                    ),
                  ),
                  AppIcon(
                    AppIcons.chevronForward,
                    size: AppSizes.iconSm,
                    color: c.text,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
