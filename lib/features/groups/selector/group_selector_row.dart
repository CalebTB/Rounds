import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../group_summary.dart';
import 'group_next_line.dart';
import 'group_selector_tile.dart';

/// One group in the selector's menu (V2SelectorOpen), as a row of the
/// menu's bordered list (`AppMenuRow`; Menus piece 1): the group's tile,
/// its name in `body-strong` over its next event in `footnote`
/// (`groupNextLine`), then a `coral-tint` count while something waits on
/// the person there, and a tick on the current group. The name and the
/// line wrap rather than cut short, so a long name and the largest text
/// still read whole.
///
/// A tap turns the row `fill` over `durationPress` (Motion 18), inside
/// the list's edge, then calls [onPick].
class GroupSelectorRow extends ConsumerStatefulWidget {
  const GroupSelectorRow({
    super.key,
    required this.group,
    required this.place,
    required this.current,
    required this.onPick,
  });

  final GroupSummary group;

  /// Where it is among the person's groups, from 0.
  final int place;

  /// Whether it is the group selected now.
  final bool current;

  final VoidCallback onPick;

  @override
  ConsumerState<GroupSelectorRow> createState() => _GroupSelectorRowState();
}

class _GroupSelectorRowState extends ConsumerState<GroupSelectorRow> {
  bool _picked = false;

  Future<void> _tap() async {
    if (_picked) return;
    setState(() => _picked = true);
    await Future<void>.delayed(AppDurations.durationPress);
    if (mounted) widget.onPick();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final group = widget.group;
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final next = groupNextLine(
      group,
      strings: strings,
      zone: zone,
      today: today,
      locale: Localizations.localeOf(context).toString(),
    );
    final waiting = group.waitingCount;
    return Semantics(
      selected: widget.current,
      child: PickedRowGround(
        picked: _picked,
        child: AppMenuRow(
          mark: GroupSelectorTile.row(name: group.name, place: widget.place),
          title: group.name,
          detail: next,
          onTap: _tap,
          semanticLabel: [
            group.name,
            next,
            if (waiting > 0) strings.groupSelectorWaiting(waiting),
            if (widget.current) strings.groupSelectorYouAreHere,
          ].join(', '),
          end: waiting > 0 || widget.current
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space3,
                  children: [
                    if (waiting > 0)
                      AppChip(
                        label: '$waiting',
                        tone: AppChipTone.needsYou,
                        compact: true,
                      ),
                    if (widget.current)
                      AppIcon(
                        AppIcons.check,
                        color: c.text,
                        size: SelectorAmounts.tickIcon,
                      ),
                  ],
                )
              : null,
        ),
      ),
    );
  }
}

/// The ground of a row in the selector's menu: none, until the row is
/// [picked], when it turns `fill` over `durationPress` on `ease-settle`
/// (Motion 18). The list's edge clips it.
class PickedRowGround extends StatelessWidget {
  const PickedRowGround({super.key, required this.picked, required this.child});

  final bool picked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fill = context.colors.fill;
    return KeptTween<Color?>(
      tween: ColorTween(end: picked ? fill : fill.withValues(alpha: 0)),
      duration: AppDurations.durationPress,
      curve: AppEasing.easeSettle,
      builder: (context, ground, child) =>
          ColoredBox(color: ground ?? fill.withValues(alpha: 0), child: child),
      child: child,
    );
  }
}
