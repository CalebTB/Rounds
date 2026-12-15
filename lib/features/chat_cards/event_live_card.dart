import 'package:material_ui/material_ui.dart';

import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import 'chat_card_event.dart';
import 'live_card_footer.dart';
import 'live_card_frame.dart';
import 'live_card_words.dart';

/// An event made in the chat, as its live card (V2ChatCardRsvp; Chat
/// piece 5, Builds 1): who made it and when, its name, its day, time and
/// place, then Going, Maybe and Can't go with your answer filled plum
/// (Motion 5), [below] under them (piece 6's host row), and at its foot
/// the faces of those going, "4 going · 1 maybe" and Open.
class EventLiveCard extends StatelessWidget {
  const EventLiveCard({
    super.key,
    required this.card,
    required this.maker,
    required this.time,
    required this.zone,
    required this.faceOf,
    required this.onAnswer,
    required this.onOpen,
    this.below,
  });

  final ChatCardEvent card;

  /// "Sam made an event".
  final String maker;
  final String? time;
  final PhoneTimeZone zone;

  /// A face by profile id.
  final AvatarPerson Function(String personId) faceOf;
  final ValueChanged<RsvpResponse> onAnswer;
  final VoidCallback onOpen;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final twentyFourHour = MediaQuery.alwaysUse24HourFormatOf(context);
    final more = below;
    return LiveCardFrame(
      icon: AppIcons.calendarAdd,
      tile: c.coralTint,
      tileInk: c.coralInk,
      maker: maker,
      time: time,
      title: card.title,
      detail: words.liveCardWhere(card, zone, twentyFourHour: twentyFourHour),
      semanticLabel: words.chatCardEventLabel,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space3,
        children: [
          AppChoice<RsvpResponse>(
            inCard: true,
            semanticLabel: words.eventRsvpLabel,
            picked: card.myAnswer,
            options: [
              AppChoiceOption(
                value: RsvpResponse.going,
                label: words.eventRsvpGoing,
              ),
              AppChoiceOption(
                value: RsvpResponse.maybe,
                label: words.eventRsvpMaybe,
              ),
              AppChoiceOption(
                value: RsvpResponse.no,
                label: words.eventRsvpCantGo,
              ),
            ],
            onPicked: onAnswer,
          ),
          ?more,
        ],
      ),
      footer: LiveCardFooter(
        words: words.liveCardCounts(card),
        title: card.title,
        onOpen: onOpen,
        faces: [
          for (final id in card.faces[RsvpResponse.going] ?? const <String>[])
            faceOf(id),
        ],
      ),
    );
  }
}
