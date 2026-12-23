import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import 'live_card_footer.dart';
import 'live_card_frame.dart';
import 'poll_live_day.dart';

/// What a live card is of, by which its skeleton takes its size.
enum LiveCardKind {
  /// An event: its three answers.
  event,

  /// A date poll, which turns into its event once the host picks a day:
  /// its days.
  poll,
}

/// A live card still being read (Motion 51 · A card settles into the
/// chat): `fill` bars in the card's own layout (`LiveCardShell`), at its
/// full size, so its words crossfade in and nothing above or below it
/// moves. An event's holds its three answers; a date poll's holds
/// `LiveCardAmounts.daysShown` days, the most a card shows.
///
/// It shows at once, with no quiet wait: the thread already waited for its
/// cards (`ChatRoomCards.readWith`).
class LiveCardSkeleton extends ConsumerWidget {
  const LiveCardSkeleton({super.key, required this.kind});

  final LiveCardKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: words.loadingLabel,
      child: ExcludeSemantics(
        child: LiveCardShell(
          maker: const Row(
            spacing: AppSpacing.space2,
            children: [
              SkeletonBlock.circle(size: AppSizes.avatarSm),
              Expanded(
                child: SkeletonText(
                  style: AppTextStyles.captionStrong,
                  widthFactor: LiveCardAmounts.skeletonMaker,
                ),
              ),
            ],
          ),
          name: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SkeletonText(
                style: AppTextStyles.title2,
                widthFactor: LiveCardAmounts.skeletonTitle,
              ),
              SkeletonText(
                style: AppTextStyles.footnote,
                widthFactor: LiveCardAmounts.skeletonDetail,
              ),
            ],
          ),
          body: switch (kind) {
            LiveCardKind.event => _answers(words),
            LiveCardKind.poll => _days(
              words,
              CalendarDay.of(
                ref
                    .watch(phoneTimeZoneProvider)
                    .wallClock(ref.watch(clockProvider).now()),
              ),
            ),
          },
          footer: HeldPlace(
            over: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: SkeletonText(
                    style: AppTextStyles.footnote,
                    widthFactor: LiveCardAmounts.skeletonFooter,
                  ),
                ),
                SkeletonBlock(
                  width: AppSpacing.space8,
                  height: AppSpacing.space3,
                ),
              ],
            ),
            child: LiveCardFooter(
              words: words.chatCardNoAnswers,
              title: '',
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
  }

  /// The answers, over the gap `EventLiveCard` keeps for its host's row.
  static Widget _answers(AppLocalizations words) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.space3,
    children: [
      HeldPlace(
        over: const SkeletonBlock(
          height: double.infinity,
          radius: AppRadii.radiusMd,
        ),
        child: AppChoice<RsvpResponse>(
          inCard: true,
          semanticLabel: words.eventRsvpLabel,
          picked: null,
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
          onPicked: (_) {},
        ),
      ),
      const SizedBox.shrink(),
    ],
  );

  static Widget _days(AppLocalizations words, CalendarDay today) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < LiveCardAmounts.daysShown; i++)
        HeldPlace(
          over: const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.space2),
            child: SkeletonBlock(
              height: double.infinity,
              radius: AppRadii.radiusMd,
            ),
          ),
          child: PollLiveDay(
            day: today,
            today: today,
            count: words.pollCanCount(0, 0),
            mine: null,
            first: i == 0,
            onVote: (_) {},
          ),
        ),
    ],
  );
}
