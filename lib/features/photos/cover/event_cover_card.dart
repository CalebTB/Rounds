import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/event_cover_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'event_cover_picture.dart';
import 'event_covers.dart';

/// A card with a picture across its top, edge to edge, over what an
/// `AppCard` of its [kind] holds (V2HomeUpNextCover, V2EventsPastCover,
/// V2CoverPick). With no picture ([shown] false) it is that `AppCard`,
/// line for line, so a list of both looks as one.
///
/// A picture that comes or goes while the card shows opens and folds the
/// room for itself (`Unfold`).
class PictureTopCard extends StatelessWidget {
  const PictureTopCard({
    super.key,
    required this.picture,
    required this.height,
    required this.shown,
    required this.child,
    this.kind = AppCardKind.standard,
    this.padding,
    this.onTap,
    this.tapHeard = true,
  });

  final Widget picture;

  /// How tall the picture is; its width is the card's.
  final double height;
  final bool shown;

  /// What the card holds, inside [padding].
  final Widget child;
  final AppCardKind kind;

  /// The kind's own unless given.
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  /// As `AppCard.tapHeard`.
  final bool tapHeard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hero = kind == AppCardKind.hero;
    final corner = Radius.circular(
      hero ? AppRadii.radiusLg : AppRadii.radiusMd,
    );
    final card = TapSlopScope(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.all(corner),
          border: Border.all(color: c.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Unfold(
              open: shown,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: corner),
                child: SizedBox(height: height, child: picture),
              ),
            ),
            Padding(
              padding:
                  padding ??
                  EdgeInsets.all(
                    kind == AppCardKind.standard
                        ? AppSpacing.space3
                        : AppSpacing.space4,
                  ),
              child: child,
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, heard: tapHeard, child: card);
  }
}

/// A [PictureTopCard] of an event, with its cover at its top while it has
/// one: Home's Up next, Home's Last weekend and a past event's card.
///
/// The picture is what grows to the top of the event as the card opens
/// (Motion 61, `CardOpenPicture`).
class EventCoverCard extends ConsumerWidget {
  const EventCoverCard({
    super.key,
    required this.eventId,
    required this.height,
    required this.child,
    this.kind = AppCardKind.standard,
    this.onTap,
    this.tapHeard = true,
  });

  final String eventId;
  final double height;
  final Widget child;
  final AppCardKind kind;
  final VoidCallback? onTap;
  final bool tapHeard;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PictureTopCard(
    shown: ref.watch(
      eventCoverProvider(eventId).select((cover) => cover.onCards),
    ),
    height: height,
    kind: kind,
    onTap: onTap,
    tapHeard: tapHeard,
    picture: CardOpenPicture(
      corners: BorderRadius.vertical(
        top: Radius.circular(
          kind == AppCardKind.hero ? AppRadii.radiusLg : AppRadii.radiusMd,
        ),
      ),
      child: EventCoverPicture(eventId: eventId),
    ),
    child: child,
  );
}

/// An event's row with its cover, small, at its end after [child] while it
/// has one (V2EventsCovers, V2HomeUpNextCover's Coming up). A word that
/// wouldn't fit beside it puts it under (`TextAndEnd`).
class EventCoverRow extends ConsumerWidget {
  const EventCoverRow({super.key, required this.eventId, required this.child});

  final String eventId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(
      eventCoverProvider(eventId).select((cover) => cover.onCards),
    );
    if (!shown) return child;
    const corners = BorderRadius.all(Radius.circular(AppRadii.radiusSm));
    return TextAndEnd(
      endMaxShare: null,
      beside: AppSpacing.space3,
      underGap: AppSpacing.space3,
      text: child,
      end: ClipRRect(
        borderRadius: corners,
        child: SizedBox(
          width: EventCoverAmounts.rowWidth,
          height: EventCoverAmounts.rowHeight,
          child: CardOpenPicture(
            corners: corners,
            child: EventCoverPicture(eventId: eventId, small: true),
          ),
        ),
      ),
    );
  }
}
