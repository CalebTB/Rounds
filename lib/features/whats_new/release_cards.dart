import '../../core/widgets/icons/app_icons.dart';
import 'cards/crew_chat_picture.dart';
import 'cards/nudge_picture.dart';
import 'cards/plans_picture.dart';
import 'cards/react_reply_picture.dart';
import 'whats_new_card.dart';

/// The version these cards are for. The release check (Part D,
/// `scripts/release.py`) reads this line and compares it with
/// `pubspec.yaml`'s version, so it stays exactly so, on its own line.
/// Release prep replaces it, the release below, and the last release's
/// card strings and pictures (`cards/`, and the `whatsNew…` card strings)
/// with the new set (whats-new-1, Decided 16).
const whatsNewVersion = '1.6.0';

/// This build's What's new, or null while the app has no cards for any
/// version (a dev build between releases), so nothing shows and the
/// Settings row hides.
///
/// 1.6.0: four cards in the boards' order (V2WhatsNew, V2WhatsNewCard),
/// then Also new (V2WhatsNewAlso), from whats-new-1's Decided 14.
WhatsNewRelease? currentRelease() => _release;

final _release = WhatsNewRelease(
  version: whatsNewVersion,
  cards: [
    WhatsNewCard(
      id: 'reactReply',
      title: (l10n) => l10n.whatsNewReactReplyTitle,
      line: (l10n) => l10n.whatsNewReactReplyLine,
      where: (l10n) => l10n.whatsNewReactReplyWhere,
      picture: (_) => const ReactReplyPicture(),
      pictureLabel: (l10n) => l10n.whatsNewReactReplyPictureLabel,
    ),
    WhatsNewCard(
      id: 'crewChat',
      title: (l10n) => l10n.whatsNewCrewChatTitle,
      line: (l10n) => l10n.whatsNewCrewChatLine,
      where: (l10n) => l10n.whatsNewCrewChatWhere,
      picture: (_) => const CrewChatPicture(),
      pictureLabel: (l10n) => l10n.whatsNewCrewChatPictureLabel,
    ),
    WhatsNewCard(
      id: 'plansFromMessage',
      title: (l10n) => l10n.whatsNewPlansTitle,
      line: (l10n) => l10n.whatsNewPlansLine,
      where: (l10n) => l10n.whatsNewPlansWhere,
      picture: (_) => const PlansPicture(),
      pictureLabel: (l10n) => l10n.whatsNewPlansPictureLabel,
    ),
    WhatsNewCard(
      id: 'nudge',
      title: (l10n) => l10n.whatsNewNudgeTitle,
      line: (l10n) => l10n.whatsNewNudgeLine,
      where: (l10n) => l10n.whatsNewNudgeWhere,
      picture: (_) => const NudgePicture(),
      pictureLabel: (l10n) => l10n.whatsNewNudgePictureLabel,
    ),
  ],
  also: [
    WhatsNewAlsoLine(
      icon: AppIcons.ticket,
      words: (l10n) => l10n.whatsNewAlsoOneOffs,
    ),
    WhatsNewAlsoLine(
      icon: AppIcons.poll,
      words: (l10n) => l10n.whatsNewAlsoPolls,
    ),
    WhatsNewAlsoLine(
      icon: AppIcons.at,
      words: (l10n) => l10n.whatsNewAlsoMention,
    ),
    WhatsNewAlsoLine(
      icon: AppIcons.planSplit,
      words: (l10n) => l10n.whatsNewAlsoCost,
    ),
    WhatsNewAlsoLine(
      icon: AppIcons.bellOff,
      words: (l10n) => l10n.whatsNewAlsoMute,
    ),
  ],
);
