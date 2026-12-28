import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'group_theme_providers.dart';
import 'group_theme_view.dart';

/// Theme (V2ThemePick, V2ThemePicked, V2ThemeFailed; themes-1 Part C): the
/// owner of a group with Rounds+ picks the look everyone in it sees.
/// Pushed from Group settings inside its tab (`AppRoutes.groupThemeSegment`), keeping
/// the tab bar, with back to Group settings.
///
/// A tap is the pick: the check moves and, for the group on screen, the
/// whole app crossfades to the theme (Motion 72), with nothing to confirm.
/// If it can't be saved, the look goes back and a toast says so.
///
/// Group settings has read everything it shows, so it needs no loading
/// state of its own. If the group's Rounds+ ends while it is open, or the
/// person no longer owns the group, it goes back to Group settings.
class GroupThemeScreen extends ConsumerWidget {
  const GroupThemeScreen({super.key, this.groupId});

  /// The group to pick for: one of the person's groups, opened from Your
  /// groups without switching to it. Null for the selected group.
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = this.groupId ?? ref.watch(currentGroupIdProvider);
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.manageTitle,
        onBack: () => context.pop(),
      ),
      body: Semantics(
        namesRoute: true,
        label: strings.groupThemeTitle,
        child: groupId == null
            ? const SizedBox.shrink()
            : _Picker(key: ValueKey(groupId), groupId: groupId),
      ),
    );
  }
}

class _Picker extends ConsumerWidget {
  const _Picker({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(groupThemeCanPickProvider(groupId), (_, canPick) {
      if (canPick == false && context.canPop()) context.pop();
    });
    final groupName = ref.watch(
      crewGroupProvider(groupId).select((group) => group.value?.name),
    );
    final picked = ref.watch(groupThemePickProvider(groupId));
    return WhileShown(
      listen: liveGroupLimitsProvider(groupId),
      child: groupName == null || picked == null
          ? const SizedBox.shrink()
          : GroupThemeView(
              groupName: groupName,
              picked: picked,
              onPick: (theme) {
                // The last pick's toast goes, so its Retry can't undo this
                // one.
                final toasts = ToastHost.maybeOf(context)?..hide();
                unawaited(
                  _pick(
                    toasts,
                    AppLocalizations.of(context),
                    ref.read(pickGroupThemeProvider),
                    theme,
                  ),
                );
              },
            ),
    );
  }

  /// Reads nothing from the page, so Retry still works once it is closed.
  Future<void> _pick(
    ToastController? toasts,
    AppLocalizations strings,
    Future<bool> Function(String groupId, GroupTheme theme) pick,
    GroupTheme theme,
  ) async {
    if (await pick(groupId, theme)) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.groupThemeFailed,
        onRetry: () => unawaited(_pick(toasts, strings, pick, theme)),
      ),
    );
  }
}
