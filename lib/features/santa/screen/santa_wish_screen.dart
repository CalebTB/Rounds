import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../state/santa_answer_controller.dart';
import '../state/santa_providers.dart';
import 'santa_header.dart';
import 'santa_skeleton.dart';
import 'your_wish_list.dart';

/// Your wish list after the draw, pushed over the Secret Santa from its
/// Your wish list row (MvpSantaMatch, whose row opens MvpSantaIn's list):
/// "Your wish list" and "Your Santa can see it.", then the note and the
/// link tiles, editable as before the draw (screen build notes, set 9).
/// Back names Secret Santa.
class SantaWishScreen extends ConsumerWidget {
  const SantaWishScreen({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final santa = ref.watch(shownSantaProvider(eventId));
    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(AppRoutes.santaOn(EventTab.of(context).root, eventId));
      }
    }

    return AppScreen(
      topBar: AppTopBar.pushed(parentTitle: strings.santaTitle, onBack: back),
      body: LoadView(
        hasContent: santa.hasValue,
        failed: santa.hasError && !santa.hasValue,
        working: santa.isLoading,
        onRefresh: () => ref.refresh(santaDetailProvider(eventId).future),
        content: (context) => ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.space6),
          children: [
            ContentMargins(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SantaHeader(
                    title: strings.santaYourWishList,
                    line: strings.santaWishRowNote,
                  ),
                  YourWishList(
                    eventId: eventId,
                    saved: santa.requireValue.myWish,
                  ),
                ],
              ),
            ),
          ],
        ),
        loading: (context) => const SantaSkeleton(),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: ErrorState(
                title: strings.santaLoadFailedTitle,
                message: strings.santaLoadFailedMessage,
                retrying: retrying,
                onRetry: onRetry,
              ),
            ),
        onRetry: () => ref.invalidate(santaDetailProvider(eventId)),
      ),
    );
  }
}
