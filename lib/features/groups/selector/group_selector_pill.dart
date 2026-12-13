import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../one_offs/my_one_offs.dart';
import '../my_groups.dart';
import 'group_selector_route.dart';
import 'group_selector_tile.dart';
import 'one_off_mark.dart';
import '../../../core/navigation/group_switch_motion.dart';

/// The group selector in the top bar (V2SelectorHome): a `fill` pill, at
/// least `icon-button` tall, with the current group's tile, its name in
/// `headline` and a chevron. The name is cut short with an ellipsis rather
/// than push the bar's buttons off. A tap opens the menu
/// (`GroupSelectorRoute`).
///
/// Inside a one-off (Sprint 17) it names the one-off, with its round
/// ticket mark (V2OneOffInside).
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
  /// What was switched away from, while the crossfade plays.
  _Named? _from;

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
    if (fromId == null || fromId == _currentId) return;
    final from = _named(fromId);
    if (from == null) return;
    _from = from;
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted) setState(() => _from = null);
    });
    SchedulerBinding.instance.addPostFrameCallback((_) => motion.crossfaded());
  }

  /// The one-off the person is inside, or else their selected group.
  String? get _currentId =>
      ref.read(currentOneOffIdProvider) ?? ref.read(currentGroupIdProvider);

  /// The mark and name of the group or one-off with [id], or null when it
  /// isn't one of the person's.
  _Named? _named(String id) {
    final groups = ref.read(myGroupsProvider).value ?? const [];
    final place = groups.indexWhere((g) => g.groupId == id);
    if (place >= 0) {
      final group = groups[place];
      return (
        name: group.name,
        mark: GroupSelectorTile.pill(name: group.name, place: place),
      );
    }
    final oneOff = ref.read(myOneOffsProvider.notifier).of(id);
    if (oneOff == null) return null;
    return (name: oneOff.title, mark: const OneOffMark.pill());
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(myGroupsProvider)
      ..watch(myOneOffsProvider);
    final id =
        ref.watch(currentOneOffIdProvider) ?? ref.watch(currentGroupIdProvider);
    final current = id == null ? null : _named(id);
    if (current == null) return const SizedBox.shrink();
    final c = context.colors;
    final from = _from;
    Widget named = _MarkAndName(current);
    if (from != null) {
      named = Stack(
        children: [
          FadeTransition(opacity: _fade, child: named),
          // The old name fades out inside the new name's width.
          Positioned.fill(
            child: ClipRect(
              child: FadeTransition(
                opacity: ReverseAnimation(_fade),
                child: _MarkAndName(from),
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
      ).groupSelectorLabel(current.name),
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

/// A group's or one-off's name and the mark drawn before it.
typedef _Named = ({String name, Widget mark});

/// The group's tile, or the one-off's mark, and its name, cut short with
/// an ellipsis.
class _MarkAndName extends StatelessWidget {
  const _MarkAndName(this.named);

  final _Named named;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        named.mark,
        Flexible(
          child: Text(
            named.name,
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
