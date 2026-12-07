import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../group_summary.dart';
import '../my_groups.dart';
import 'group_selector_route.dart';
import 'group_selector_tile.dart';
import '../../../core/navigation/group_switch_motion.dart';

/// The group selector in the top bar (V2SelectorHome): a `fill` pill, at
/// least `icon-button` tall, with the current group's tile, its name in
/// `headline` and a chevron. The name is cut short with an ellipsis rather
/// than push the bar's buttons off. A tap opens the menu
/// (`GroupSelectorRoute`).
///
/// Built afresh after a switch, it plays Motion 18's crossfade: the old
/// group's tile and name fade out as the new ones fade in, over
/// `durationFast`, while the pill takes the new name's width in one step.
/// With Reduce Motion on it is the same crossfade; nothing moves.
class GroupSelectorPill extends ConsumerStatefulWidget {
  const GroupSelectorPill({super.key});

  @override
  ConsumerState<GroupSelectorPill> createState() => _GroupSelectorPillState();
}

class _GroupSelectorPillState extends ConsumerState<GroupSelectorPill>
    with SingleTickerProviderStateMixin {
  /// The group switched away from, while the crossfade plays.
  ({GroupSummary group, int place})? _from;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    final motion = ref.read(groupSwitchMotionProvider);
    final fromId = motion.from;
    if (fromId == null || fromId == ref.read(currentGroupIdProvider)) return;
    final groups = ref.read(myGroupsProvider).value ?? const [];
    final place = groups.indexWhere((g) => g.groupId == fromId);
    if (place < 0) return;
    _from = (group: groups[place], place: place);
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _from = null);
    });
    SchedulerBinding.instance.addPostFrameCallback((_) => motion.crossfaded());
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(myGroupsProvider).value ?? const [];
    final id = ref.watch(currentGroupIdProvider);
    final place = groups.indexWhere((g) => g.groupId == id);
    if (place < 0) return const SizedBox.shrink();
    final group = groups[place];
    final c = context.colors;
    final from = _from;
    Widget named = _TileAndName(group: group, place: place);
    if (from != null) {
      named = Stack(
        children: [
          FadeTransition(opacity: _fade, child: named),
          // The old name fades out inside the new name's width.
          Positioned.fill(
            child: ClipRect(
              child: FadeTransition(
                opacity: ReverseAnimation(_fade),
                child: _TileAndName(group: from.group, place: from.place),
              ),
            ),
          ),
        ],
      );
    }
    return Pressable(
      onTap: () => _open(context),
      semanticLabel: AppLocalizations.of(
        context,
      ).groupSelectorLabel(group.name),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.iconButton),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.fill,
              borderRadius: BorderRadius.circular(AppRadii.radiusPill),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.space1,
                AppSpacing.space1,
                AppSpacing.space3,
                AppSpacing.space1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  Flexible(child: named),
                  AppIcon(
                    AppIcons.chevronDown,
                    color: c.text,
                    size: SelectorAmounts.chevronIcon,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    Navigator.of(context, rootNavigator: true).push(
      GroupSelectorRoute(
        anchor: anchor,
        reduceMotion: ReduceMotion.isOn(context),
        scrim: context.colors.scrim,
        menuLabel: AppLocalizations.of(context).groupSelectorMenuLabel,
      ),
    );
  }
}

/// The group's tile and its name, cut short with an ellipsis.
class _TileAndName extends StatelessWidget {
  const _TileAndName({required this.group, required this.place});

  final GroupSummary group;
  final int place;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        GroupSelectorTile.pill(name: group.name, place: place),
        Flexible(
          child: Text(
            group.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: AppTextStyles.headline.copyWith(color: context.colors.text),
          ),
        ),
      ],
    );
  }
}
