import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/after_home/after_home_show.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'offer/tour_offer_group.dart';
import 'offer/tour_offer_window.dart';
import 'tour_providers.dart';
import 'tour_runner.dart';

/// Opens the tour's offer, the What's new window alone over the blurred
/// Home (tour-1, Builds 5). Read through `tourOfferOpenerProvider`, so the
/// gate's tests can put a fake in its place.
class TourOfferOpener {
  const TourOfferOpener();

  /// Shows the offer through [door]: rising after setup, already there at
  /// a cold start (Motion 47). Completes true when Show me was tapped, and
  /// false when it was closed any other way. Starting the tour on Show me
  /// is the opener's own (`TourRunner.start`, from `TourStart.offer`):
  /// once the window has gone, the tour plays over [context], and this
  /// completes when the tour has ended.
  ///
  /// It names the selected group (`tourOfferGroupProvider`). With no group
  /// to name it shows nothing and completes false.
  Future<bool> open(BuildContext context, AfterHomeDoor door) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final group = await container.read(tourOfferGroupProvider.future);
    if (group == null || !context.mounted) return false;
    final showMe = await showAppWindow<bool>(
      context: context,
      label: AppLocalizations.of(context).tourOfferTitle,
      rise: door == AfterHomeDoor.afterSetup,
      builder: (context) {
        void close(bool started) {
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.of(context).pop(started);
          }
        }

        return TourOfferWindow(
          group: group,
          onShowMe: () => close(true),
          onClose: () => close(false),
        );
      },
    );
    if (showMe != true) return false;
    if (context.mounted) {
      await container
          .read(tourRunnerProvider)
          .start(context, from: TourStart.offer);
    }
    return true;
  }
}
