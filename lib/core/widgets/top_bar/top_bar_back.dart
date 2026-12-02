import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// The back button of a pushed screen: the chevron and the parent's name
/// in `headline`, or in [nameStyle] where a board draws it otherwise
/// (Event chat's `body`, MvpChat). When the name would not fit, the
/// chevron shows alone (TopBar README).
class TopBarBack extends StatelessWidget {
  const TopBarBack({
    super.key,
    required this.parent,
    required this.onBack,
    this.nameStyle,
  });

  /// The parent screen's title.
  final String parent;
  final VoidCallback onBack;

  /// The name's style: `headline` unless given.
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = (nameStyle ?? AppTextStyles.headline).copyWith(color: c.text);
    return LayoutBuilder(
      builder: (context, constraints) {
        final showName = _nameFits(context, style, constraints.maxWidth);
        return Pressable(
          onTap: onBack,
          semanticLabel: AppLocalizations.of(context).topBarBack(parent),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.tapMin,
                minHeight: AppSizes.tapMin,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.back, color: c.text),
                  if (showName)
                    Flexible(
                      child: Text(
                        parent,
                        style: style,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  bool _nameFits(BuildContext context, TextStyle style, double room) {
    final painter = TextPainter(
      text: TextSpan(text: parent, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final fits = AppSizes.iconMd + painter.width <= room;
    painter.dispose();
    return fits;
  }
}
