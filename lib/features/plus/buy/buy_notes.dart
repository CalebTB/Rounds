import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../../core/clock/phone_today.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'buy_day.dart';
import 'buy_state.dart';

/// The one line over the plans, in the middle of its own ground: coral when
/// a purchase failed (V2PlusBuyFailed), quiet when Restore found nothing or
/// Apple can't be reached (V2PlusRestoreNone, Decided 15).
class BuyStatusLine extends StatelessWidget {
  const BuyStatusLine({super.key, required this.line});

  final BuyLine line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final (words, ground, ink) = switch (line) {
      BuyLine.failed => (strings.plusBuyFailed, c.coralTint, c.coralInk),
      BuyLine.noneFound => (strings.plusBuyNoneFound, c.fill, c.text),
      BuyLine.noStore => (strings.plusBuyNoStore, c.fill, c.text),
    };
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ground,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Text(
            words,
            textAlign: TextAlign.center,
            style: AppTextStyles.calloutStrong.copyWith(color: ink),
          ),
        ),
      ),
    );
  }
}

/// What stands in the plans' place when there is nothing to buy now: on its
/// way (V2PlusBuySlow), waiting for a parent (V2PlusBuyPending), someone
/// has it (V2PlusTaken), or this phone can't buy (V2PlusDroidBuy). Null in
/// the phases that show the plans.
class BuyNote extends ConsumerWidget {
  const BuyNote({super.key, required this.state, required this.groupName});

  final BuyState state;
  final String? groupName;

  /// Whether [phase] has a note in place of its plans.
  static bool shows(BuyPhase phase) => switch (phase) {
    BuyPhase.slow ||
    BuyPhase.waiting ||
    BuyPhase.taken ||
    BuyPhase.onlyIphone => true,
    BuyPhase.selling || BuyPhase.paying || BuyPhase.thanks => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    switch (state.phase) {
      case BuyPhase.slow:
        return _Card(
          title: strings.plusBuySlowTitle,
          detail: strings.plusBuySlowDetail,
          ground: c.mintTint,
          ink: c.mintInk,
        );
      case BuyPhase.waiting:
        return _Card(
          title: strings.plusBuyPendingTitle,
          detail: strings.plusBuyPendingDetail,
          ground: c.sunnyTint,
          ink: c.sunnyInk,
        );
      case BuyPhase.taken:
        final pass = state.pass;
        final name = pass?.buyerName;
        final id = pass?.buyerId;
        final theirs = name != null && !(pass?.isBuyer ?? false);
        return _Card(
          title: theirs
              ? strings.plusBuyTaken(name)
              : (pass?.isBuyer ?? false)
              ? strings.plusBuyTakenYou
              : strings.plusBuyTakenAlready,
          detail: theirs
              ? _since(context, ref, pass?.since)
              : strings.plusBuyTakenPaid,
          ground: c.mintTint,
          ink: c.mintInk,
          face: theirs && id != null
              ? AppAvatar(
                  name: name,
                  color: AvatarColor.forPerson(id),
                  personId: id,
                )
              : null,
        );
      case BuyPhase.onlyIphone:
        return _Card(
          title: strings.plusBuyOnlyIphoneTitle,
          detail: strings.plusBuyOnlyIphoneDetail(groupName ?? ''),
          ground: c.surface,
          ink: c.text,
        );
      case BuyPhase.selling || BuyPhase.paying || BuyPhase.thanks:
        return const SizedBox.shrink();
    }
  }

  /// "They got it a minute ago, so there's nothing to pay."
  static String _since(BuildContext context, WidgetRef ref, DateTime? since) {
    final strings = AppLocalizations.of(context);
    if (since == null) return strings.plusBuyTakenPaid;
    final clock = ref.watch(clockProvider);
    if (clock.now().difference(since) < PlusBuyTiming.justNow) {
      return strings.plusBuyTakenNow;
    }
    final zone = ref.watch(phoneTimeZoneProvider);
    if (zone.dayOf(since) == PhoneToday.of(clock, zone).day) {
      return strings.plusBuyTakenToday;
    }
    return strings.plusBuyTakenOn(buyDay(context, ref, since));
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.detail,
    required this.ground,
    required this.ink,
    this.face,
  });

  final String title;
  final String detail;
  final Color ground;
  final Color ink;
  final Widget? face;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.space4,
          AppSpacing.space3,
          AppSpacing.space3,
          AppSpacing.space3,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  WidestWordFits(
                    child: Text(
                      title,
                      style: AppTextStyles.calloutStrong.copyWith(color: ink),
                    ),
                  ),
                  WidestWordFits(
                    child: Text(
                      detail,
                      style: AppTextStyles.footnote.copyWith(color: ink),
                    ),
                  ),
                ],
              ),
            ),
            ?face,
          ],
        ),
      ),
    ),
  );
}
