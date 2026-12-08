import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'circle.dart';
import 'circle_form_page.dart';
import 'circle_skeleton.dart';
import 'circles_providers.dart';

/// New circle (V2CircleNew), or Edit circle with [circleId]: full screen,
/// outside the tabs, with no tab bar, rising over Crew as Create event
/// does. Cancel, the title in the middle, and the main button pinned at
/// the bottom (`CircleFormPage`).
///
/// It waits for the group, and for Edit the circle too: the skeleton, then
/// the error state with Try again if a read fails. A circle that isn't
/// yours to edit any more, deleted, you taken out, or not started by you,
/// shows the way back to Crew.
class CircleFormScreen extends ConsumerWidget {
  const CircleFormScreen({super.key, this.circleId});

  /// The circle to change; null for New circle.
  final String? circleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    final me = ref.watch(currentPersonProvider)?.id;
    final crew = groupId == null ? null : ref.watch(crewGroupProvider(groupId));
    final circles = groupId == null || circleId == null
        ? null
        : ref.watch(groupCirclesProvider(groupId));
    final circle = _find(circles?.value);
    final gone =
        circles != null &&
        circles.hasValue &&
        (circle == null || !circle.isCreator(me));
    final reads = [?crew, ?circles];
    final loaded =
        crew != null &&
        crew.hasValue &&
        (circleId == null || (circles?.hasValue ?? false));

    void close() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.crew);
      }
    }

    return Scaffold(
      body: AppScreen(
        topBar: AppTopBar.form(
          title: circleId == null
              ? strings.circleFormNewTitle
              : strings.circleFormEditTitle,
          onCancel: close,
        ),
        body: LoadView(
          hasContent: loaded && !gone,
          failed: gone || reads.any((read) => read.hasError && !read.hasValue),
          working: !gone && reads.any((read) => read.isLoading),
          content: (context) => CircleFormPage(
            key: ValueKey(circleId),
            groupId: groupId!,
            group: crew!.requireValue,
            personId: me,
            circle: circle,
          ),
          loading: (context) => const CircleSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: gone
                    ? ErrorState.wayBack(
                        title: strings.circleGoneTitle,
                        message: strings.circleGoneMessage,
                        backLabel: strings.circleGoneBack(strings.tabCrew),
                        onBack: () => context.go(AppRoutes.crew),
                      )
                    : ErrorState(
                        title: strings.circleFormLoadFailedTitle,
                        message: strings.circleFormLoadFailedMessage,
                        retrying: retrying,
                        onRetry: onRetry,
                      ),
              ),
          onRetry: () {
            if (groupId == null) return;
            if (crew == null || !crew.hasValue) {
              ref.invalidate(crewGroupProvider(groupId));
            }
            if (circleId != null && !(circles?.hasValue ?? false)) {
              ref.invalidate(groupCirclesProvider(groupId));
            }
          },
        ),
      ),
    );
  }

  Circle? _find(List<Circle>? circles) {
    for (final circle in circles ?? const <Circle>[]) {
      if (circle.id == circleId) return circle;
    }
    return null;
  }
}
