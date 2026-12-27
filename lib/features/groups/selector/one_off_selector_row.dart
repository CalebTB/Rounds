import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../one_offs/one_off.dart';
import '../../one_offs/one_off_words.dart';
import 'group_selector_row.dart';
import 'one_off_mark.dart';

/// One one-off in the selector's menu (V2SelectorOpen, Sprint 17), drawn
/// as a group's row is (`GroupSelectorRow`): its ticket mark, its name in
/// `body-strong` over "Sat, Dec 19 · You're hosting", its day, or "Over ·
/// Sat, Nov 14" once it is over (`oneOffSelectorLine`), each on one line,
/// and a tick on the one-off the person is inside. A row of the bordered
/// list under the One-offs heading.
///
/// A tap turns the row `fill` over `durationPress`, then calls [onPick].
class OneOffSelectorRow extends ConsumerStatefulWidget {
  const OneOffSelectorRow({
    super.key,
    required this.oneOff,
    required this.current,
    required this.onPick,
  });

  final OneOff oneOff;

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
    return Semantics(
      selected: widget.current,
      child: PickedRowGround(
        picked: _picked,
        child: AppMenuRow(
          mark: const OneOffMark.row(),
          title: oneOff.title,
          detail: line,
          titleMaxLines: 1,
          detailMaxLines: 1,
          onTap: _tap,
          semanticLabel: [
            oneOff.title,
            line,
            if (widget.current) strings.groupSelectorYouAreHere,
          ].join(', '),
          end: widget.current
              ? AppIcon(
                  AppIcons.check,
                  color: c.text,
                  size: SelectorAmounts.tickIcon,
                )
              : null,
        ),
      ),
    );
  }
}
