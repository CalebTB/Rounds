import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/state/while_shown.dart';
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
/// the pick are known (`UnfoldingRow`).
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
    final picked = ref.watch(groupThemePickProvider(groupId));
    return WhileShown(
      listen: liveGroupLimitsProvider(groupId),
      child: UnfoldingRow(
        open: picked != null,
        row: picked == null
            ? const SizedBox.shrink()
            : AppListRow(
                title: strings.groupThemeTitle,
                kind: AppListRowKind.setting,
                trailing: AppRowValue(picked.label(strings)),
                onTap: opens ? () => unawaited(openGroupTheme(context)) : null,
              ),
      ),
    );
  }
}
