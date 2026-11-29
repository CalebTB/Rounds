import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../host/santa_host_setup.dart';
import '../models/santa_answer.dart';
import '../models/santa_detail.dart';
import '../widgets/match_card_controller.dart';
import 'santa_ask_card.dart';
import 'santa_header.dart';
import 'santa_match_section.dart';
import 'santa_not_in_draw.dart';
import 'santa_overline.dart';
import 'santa_people.dart';
import 'santa_whos_in.dart';
import 'your_wish_list.dart';

/// The Secret Santa screen's one scroll, in the state [detail] is in:
///
/// - Before you answer (MvpSanta): the header, "Are you in?", and who's in
///   so far.
/// - Signed up (MvpSantaIn): the same, then your wish list. "Not this
///   year" hides it.
/// - The host, before the draw: the header, host setup
///   (`SantaHostSetup`: the gift limit, the pairs, who's in and Draw
///   names), then the same "Are you in?" and wish list (Sprint 3 note,
///   decision 8).
/// - Drawn (MvpSantaMatch, MvpSantaRevealed): your match card with your
///   match's wish list under it, then the row to your own wish list; or,
///   for someone who wasn't in the draw, a card saying names are drawn.
class SantaPage extends StatelessWidget {
  const SantaPage({
    super.key,
    required this.detail,
    required this.drawPlaying,
    required this.people,
    required this.line,
    required this.matchCard,
    required this.matchArrives,
    required this.onOpenWish,
  });

  final SantaDetail detail;

  /// Whether the host's draw is still playing Motion 24: the setup stays
  /// until its ring has closed, even once the names are drawn.
  final bool drawPlaying;
  final SantaPeople people;

  /// Whether [detail] shows as before the draw: it is, or the host's draw
  /// is still playing.
  static bool opensFor(SantaDetail detail, {required bool drawPlaying}) =>
      !detail.isDrawn || (detail.isHost && drawPlaying);

  /// The line under the title (`SantaWords.santaLine`).
  final String line;
  final MatchCardController matchCard;
  final bool matchArrives;
  final VoidCallback onOpenWish;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final open = opensFor(detail, drawPlaying: drawPlaying);
    return ListView(
      // A new list once names are drawn, so the match card arrives at the
      // top rather than wherever the host had scrolled to Draw names.
      key: ValueKey(open),
      // The gift limit's number pad has no done key on every phone: a
      // drag on the page puts it away.
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SantaHeader(title: strings.santaTitle, line: line),
              ...open ? _open(strings) : _drawn(strings),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _open(AppLocalizations strings) => [
    if (detail.isHost)
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space5),
        child: SantaHostSetup(detail: detail),
      ),
    SantaAskCard(detail: detail, people: people),
    if (!detail.isHost)
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space3),
        child: SantaWhosIn(detail: detail, people: people),
      ),
    if (detail.myAnswer == SantaAnswer.joined) ...[
      SantaOverline(strings.santaYourWishList),
      YourWishList(
        key: const ValueKey(YourWishList),
        eventId: detail.eventId,
        saved: detail.myWish,
      ),
    ],
  ];

  List<Widget> _drawn(AppLocalizations strings) {
    final match = detail.match;
    if (match == null) return const [SantaNotInDraw()];
    return [
      SantaMatchSection(
        match: match,
        people: people,
        controller: matchCard,
        arrives: matchArrives,
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space5),
        child: AppListGroup(
          children: [
            AppListRow(
              title: strings.santaYourWishList,
              subtitle: strings.santaWishRowNote,
              kind: AppListRowKind.setting,
              onTap: onOpenWish,
            ),
          ],
        ),
      ),
    ];
  }
}
