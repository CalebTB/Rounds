import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';
import 'setup_gate.dart';

/// Where a signed-in person waits while the app finds out whether they
/// have a profile and a group. No board draws it: the circles loader on
/// `bg`, shown only once the wait passes `LoadingTiming.quietFor`, and the
/// shared error state with Try again if the look-up fails.
///
/// The Loading README puts a cold start's 64pt loader on `plum`, carrying
/// on from the launch animation. That animation (Motions 1 and 2) isn't
/// built yet and the phone's own launch screen is white, so a plum ground
/// here would flash on every quick start, against the README's "under
/// 300ms, show nothing". When the launch animation comes, this goes plum
/// with `MarkColors.onPlum`, waiting on Caleb.
class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final gate = ref.watch(setupGateProvider);
    final Widget middle;
    if (gate.hasError) {
      middle = ErrorState(
        title: strings.setupFailedTitle,
        message: strings.setupFailedMessage,
        retrying: gate.isLoading,
        onRetry: () => ref.read(setupGateProvider.notifier).retry(),
      );
    } else {
      middle = QuietStart(
        child: CirclesLoader(
          colors: MarkColors.on(c, c.bg),
          size: LoaderSize.launch,
        ),
      );
    }
    return Scaffold(
      body: ColoredBox(
        color: c.bg,
        child: SafeArea(child: AppCenteredBody(child: middle)),
      ),
    );
  }
}
