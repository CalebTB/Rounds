import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/group_landing.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../my_groups.dart';
import 'group_selector_row.dart';
import 'group_switch_motion.dart';

/// The group selector's menu card (V2SelectorOpen): `surface`, `radius-xl`,
/// `shadow-float`, `space-4` in. "Your groups" over a row for each of the
/// person's groups, oldest joined first, the current one marked
/// (`GroupSelectorRow`), then Start or join a group. Offline the saved
/// list shows, as `myGroupsProvider` serves it. Past the room it scrolls.
///
/// Picking another group closes the menu at once and selects it
/// (`selectGroup`): every tab goes back to its root for it. Picking the
/// current one only closes the menu.
class GroupSelectorMenu extends ConsumerWidget {
  const GroupSelectorMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final groups = ref.watch(myGroupsProvider).value ?? const [];
    final current = ref.watch(currentGroupIdProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusXl),
        boxShadow: context.shadows.shadowFloat,
      ),
      // A route of its own has no Material above it, so the text would
      // fall back to the debug style; the sheets do the same.
      child: Material(
        type: MaterialType.transparency,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space3,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    strings.groupSelectorYourGroups.toUpperCase(),
                    style: AppTextStyles.overline.copyWith(color: c.textMuted),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space1,
                children: [
                  for (final (place, group) in groups.indexed)
                    GroupSelectorRow(
                      group: group,
                      place: place,
                      count: groups.length,
                      current: group.groupId == current,
                      onPick: () => _pick(context, ref, group.groupId),
                    ),
                ],
              ),
              _StartOrJoin(
                label: strings.groupSelectorStartOrJoin,
                onTap: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push(AppRoutes.groupAdd);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _pick(BuildContext context, WidgetRef ref, String groupId) {
    final from = ref.read(currentGroupIdProvider);
    Navigator.of(context).pop();
    if (from == null || from == groupId) return;
    ref.read(groupSwitchMotionProvider).picked(from);
    selectGroup(ref.read, groupId);
  }
}

/// Start or join a group: a `fill` button at least `button-md` tall, in
/// `callout-strong`, a plus before the words.
class _StartOrJoin extends StatelessWidget {
  const _StartOrJoin({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonMd),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space3,
                vertical: AppSpacing.space2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.space2,
                children: [
                  AppIcon(
                    AppIcons.plus,
                    color: c.text,
                    size: SelectorAmounts.plusIcon,
                  ),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.text,
                      ),
                    ),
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
