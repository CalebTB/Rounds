import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_icon_providers.dart';
import 'app_icon_skeleton.dart';
import 'app_icon_view.dart';

/// App icon (V2AppIconPick, V2AppIconPicked; plus-2 Part B): the icon
/// everyone has and the five that come with Rounds+, for the person's own
/// phone. Pushed from Settings inside the tab it was opened from
/// (`AppRoutes.appIconOn`), keeping the tab bar, with back to Settings.
///
/// Whether the person has Rounds+ is asked each time the screen opens.
/// The first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). Pull down to ask
/// again.
///
/// Once none of their groups has Rounds+, it goes back to Settings, where
/// the row that led here has gone too: a person without it never sees
/// what it would give (hidden-1, Builds 3). It keeps what it showed on the
/// way out.
class AppIconScreen extends ConsumerStatefulWidget {
  const AppIconScreen({super.key});

  @override
  ConsumerState<AppIconScreen> createState() => _AppIconScreenState();
}

class _AppIconScreenState extends ConsumerState<AppIconScreen> {
  /// The group whose Rounds+ opens the icons, the last there was.
  String? _groupName;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final pass = ref.watch(appIconPassProvider);
    _groupName = pass.value?.groupName ?? _groupName;
    final ended = pass.hasValue && !pass.isLoading && !pass.requireValue.on;
    // Only while it shows: behind another tab it leaves when that tab is
    // back, so the page in front stays.
    if (ended && TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _leave());
    }
    final groupName = _groupName;
    return WhileShown(
      listen: liveAppIconShownProvider,
      child: AppScreen(
        topBar: AppTopBar.pushed(
          parentTitle: strings.appIconBack,
          onBack: () => context.pop(),
        ),
        body: Semantics(
          namesRoute: true,
          label: strings.appIconTitle,
          child: LoadView(
            hasContent: groupName != null,
            failed: pass.hasError && !pass.hasValue,
            working: pass.isLoading,
            onRefresh: () => ref.refresh(appIconPassProvider.future),
            content: (context) => AppIconView(groupName: groupName!),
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
      ),
    );
  }

  /// Back to Settings, once: not again while it is already on its way.
  void _leave() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.of(context).pop();
  }
}
