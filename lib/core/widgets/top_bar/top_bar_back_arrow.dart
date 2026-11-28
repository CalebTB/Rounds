import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// The back chevron on its own, in a `tap-min` target: the setup steps'
/// back (MvpGroup). A screen reader hears "Back to [parent]", or "Back".
class TopBarBackArrow extends StatelessWidget {
  const TopBarBackArrow({super.key, required this.onBack, this.parent});

  final VoidCallback onBack;

  /// The screen it goes back to, for the screen reader.
  final String? parent;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final to = parent;
    return Pressable(
      onTap: onBack,
      semanticLabel: to == null
          ? strings.topBarBackAlone
          : strings.topBarBack(to),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.tapMin,
            minHeight: AppSizes.tapMin,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: AppIcon(AppIcons.back, color: context.colors.text),
          ),
        ),
      ),
    );
  }
}
