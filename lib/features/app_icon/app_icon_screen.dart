import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_icon_providers.dart';
import 'app_icon_skeleton.dart';
import 'app_icon_view.dart';

/// App icon (V2AppIconPick, V2AppIconPicked, V2AppIconLocked; plus-2 Part
/// B): the icon everyone has and the five that come with Rounds+, for the
/// person's own phone. Pushed from Settings inside the tab it was opened
/// from (`AppRoutes.appIconOn`), keeping the tab bar, with back to
/// Settings.
///
/// Whether the person has Rounds+ is asked each time the screen opens.
/// The first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). Pull down to ask
/// again.
///
/// See Rounds+ opens the selected group's Group settings over this page,
/// where the pass will live, until the Buy screen exists (`plus-1`).
class AppIconScreen extends ConsumerWidget {
  const AppIconScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final pass = ref.watch(appIconPassProvider);
    final failed = pass.hasError && !pass.hasValue;
    final hasGroup = ref.watch(
      currentGroupIdProvider.select((groupId) => groupId != null),
    );
    return AppScreen(
      topBar: AppTopBar.pushed(
        parentTitle: strings.appIconBack,
        onBack: () => context.pop(),
      ),
      body: Semantics(
        namesRoute: true,
        label: strings.appIconTitle,
        child: LoadView(
          hasContent: pass.hasValue,
          failed: failed,
          working: pass.isLoading,
          onRefresh: () => ref.refresh(appIconPassProvider.future),
          content: (context) => AppIconView(
            pass: pass.requireValue,
            onSeePlus: hasGroup ? () => _seePlus(context) : null,
          ),
          loading: (context) => const AppIconSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: ErrorState(
                  title: strings.appIconLoadFailedTitle,
                  message: strings.appIconLoadFailedMessage,
                  retrying: retrying,
                  onRetry: onRetry,
                ),
              ),
          onRetry: () => ref.invalidate(appIconPassProvider),
        ),
      ),
    );
  }

  /// The selected group's Group settings, over this page.
  static void _seePlus(BuildContext context) {
    final here = GoRouterState.of(context).matchedLocation;
    unawaited(context.push('$here/${AppRoutes.manageSegment}'));
  }
}
