import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../one_offs/one_off.dart';
import '../../one_offs/one_off_words.dart';
import 'one_off_mark.dart';

/// One one-off in the selector's menu (V2SelectorOpen, Sprint 17), drawn
/// as a group's row is (`GroupSelectorRow`): its ticket mark, its name in
/// `body-strong` over "Sat, Dec 19 · You're hosting", its day, or "Over ·
/// Sat, Nov 14" once it is over (`oneOffSelectorLine`), and a tick on the
/// one-off the person is inside. The rows join into one list under the
/// One-offs heading.
///
/// A tap turns the row `fill` over `durationPress`, then calls [onPick].
class OneOffSelectorRow extends ConsumerStatefulWidget {
  const OneOffSelectorRow({
    super.key,
    required this.oneOff,
    required this.place,
    required this.count,
    required this.current,
    required this.onPick,
  });

  final OneOff oneOff;

  /// Where it is among the person's one-offs, from 0, of [count].
  final int place;
  final int count;

  /// Whether the person is inside it now.
  final bool current;

  final VoidCallback onPick;

  @override
  ConsumerState<OneOffSelectorRow> createState() => _OneOffSelectorRowState();
}

class _OneOffSelectorRowState extends ConsumerState<OneOffSelectorRow> {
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
    final oneOff = widget.oneOff;
    final line = oneOffSelectorLine(
      oneOff,
      strings: strings,
      zone: ref.watch(phoneTimeZoneProvider),
      now: ref.watch(clockProvider).now(),
      locale: Localizations.localeOf(context).toString(),
    );
    const md = Radius.circular(AppRadii.radiusMd);
    const xs = Radius.circular(AppRadii.radiusXs);
    final radius = BorderRadius.vertical(
      top: widget.place == 0 ? md : xs,
      bottom: widget.place == widget.count - 1 ? md : xs,
    );
    return Semantics(
      selected: widget.current,
      child: Pressable(
        onTap: _tap,
        semanticLabel: [
          oneOff.title,
          line,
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
                    const OneOffMark.row(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            oneOff.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: c.text,
                            ),
                          ),
                          Text(
                            line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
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
