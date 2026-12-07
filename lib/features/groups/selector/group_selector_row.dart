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

/// One group in the selector's menu (V2SelectorOpen): at least `row-min`
/// tall on `bg` with an `outline` edge, the group's tile, its name in
/// `body-strong` over its next event in `footnote` (`groupNextLine`), then
/// a `coral-tint` count while something waits on the person there, and a
/// tick on the current group. The rows join into one list: the first is
/// rounded `radius-md` at the top, the last at the bottom, `radius-xs`
/// between.
///
/// A tap turns the row `fill` over `durationPress` (Motion 18), then
/// calls [onPick].
class GroupSelectorRow extends ConsumerStatefulWidget {
  const GroupSelectorRow({
    super.key,
    required this.group,
    required this.place,
    required this.count,
    required this.current,
    required this.onPick,
  });

  final GroupSummary group;

  /// Where it is among the person's groups, from 0, of [count].
  final int place;
  final int count;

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
    const md = Radius.circular(AppRadii.radiusMd);
    const xs = Radius.circular(AppRadii.radiusXs);
    final first = widget.place == 0;
    final last = widget.place == widget.count - 1;
    final radius = BorderRadius.vertical(
      top: first ? md : xs,
      bottom: last ? md : xs,
    );
    final waiting = group.waitingCount;
    return Semantics(
      selected: widget.current,
      child: Pressable(
        onTap: _tap,
        semanticLabel: [
          group.name,
          next,
          if (waiting > 0) strings.groupSelectorWaiting(waiting),
          if (widget.current) strings.groupSelectorYouAreHere,
        ].join(', '),
        child: ExcludeSemantics(
          child: KeptTween<Color?>(
            tween: ColorTween(end: _picked ? c.fill : c.bg),
            duration: AppDurations.durationPress,
            curve: AppEasing.easeSettle,
            builder: (context, ground, child) => DecoratedBox(
              decoration: BoxDecoration(
                color: ground,
                borderRadius: radius,
                border: Border.all(color: c.outline),
              ),
              child: child,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                  vertical: AppSpacing.space2,
                ),
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    GroupSelectorTile.row(
                      name: group.name,
                      place: widget.place,
                    ),
                    Expanded(
                      child: _Words(name: group.name, next: next),
                    ),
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The group's name over its next event. The board keeps each to one
/// line; here they wrap rather than cut short, so a long name and the
/// largest text still read whole.
class _Words extends StatelessWidget {
  const _Words({required this.name, required this.next});

  final String name;
  final String next;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(name, style: AppTextStyles.bodyStrong.copyWith(color: c.text)),
        Text(next, style: AppTextStyles.footnote.copyWith(color: c.textMuted)),
      ],
    );
  }
}
