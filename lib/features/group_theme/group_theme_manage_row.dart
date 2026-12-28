import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/config/group_shows_plus.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/list_row/list_group_position.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'group_theme_providers.dart';
import 'group_theme_route.dart';
import 'group_theme_words.dart';

/// Group settings' Theme row (V2ThemeSettings, V2ThemeMember): "Theme" and
/// the name of the one picked. The owner's opens the picker; a member's
/// ([opens] false) is to read only.
///
/// It is there only while the group has Rounds+ (Caleb, Dec 27: a free
/// group sees nothing of it), and opens under the row above once that and
/// the pick are known (`Unfold`). Bought on this phone, that is once the
/// Buy screen has closed (`groupShowsPlusProvider`).
class GroupThemeManageRow extends ConsumerWidget {
  const GroupThemeManageRow({
    super.key,
    required this.groupId,
    required this.opens,
  });

  final String groupId;
  final bool opens;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final shows = ref.watch(groupShowsPlusProvider(groupId)).value ?? false;
    final pick = ref.watch(groupThemePickProvider(groupId));
    final picked = shows ? pick : null;
    // Drawn here and not by the row: it lies on the row's top edge, where
    // `Unfold` would cut it.
    final line = picked == null ? null : RowHairline.lineFor(context);
    return WhileShown(
      listen: liveGroupLimitsProvider(groupId),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Unfold(
            open: picked != null,
            child: picked == null
                ? const SizedBox.shrink()
                : ListGroupPosition(
                    isFirst: true,
                    child: AppListRow(
                      title: strings.groupThemeTitle,
                      kind: AppListRowKind.setting,
                      trailing: AppRowValue(picked.label(strings)),
                      onTap: opens
                          ? () => unawaited(openGroupTheme(context))
                          : null,
                    ),
                  ),
          ),
          if (line != null)
            PositionedDirectional(
              top: 0,
              start: AppSpacing.space4,
              end: 0,
              child: line,
            ),
        ],
      ),
    );
  }
}
