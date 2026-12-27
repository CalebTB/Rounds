import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/theme/whos_it_for_amounts.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One choice in the Who's it for sheet (V2CircleWho), as a row of the
/// sheet's bordered list (`AppMenuRow`; Menus piece 1): the group's or
/// circle's [mark], its [name] in `body-strong` over [line] in `footnote`
/// and `text-muted`, and a `text` tick on the one [picked].
///
/// A screen reader hears it as one of a radio group. The words wrap rather
/// than cut short, so a long name and the largest text read whole.
class WhosItForRow extends StatelessWidget {
  const WhosItForRow({
    super.key,
    required this.mark,
    required this.name,
    required this.line,
    required this.picked,
    required this.onTap,
  });

  final Widget mark;
  final String name;
  final String line;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppMenuRow(
      mark: mark,
      title: name,
      detail: line,
      onTap: onTap,
      selected: picked,
      end: picked
          ? Semantics(
              label: AppLocalizations.of(context).whosItForPicked,
              child: ExcludeSemantics(
                child: AppIcon(
                  AppIcons.check,
                  color: context.colors.text,
                  size: WhosItForAmounts.tickIcon,
                ),
              ),
            )
          : null,
    );
  }
}
