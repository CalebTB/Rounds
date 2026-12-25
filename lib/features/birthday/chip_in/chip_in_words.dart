import '../../../core/config/app_config.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../money/money_words.dart';
import '../../santa/models/wish_text.dart';
import 'data/chip_in_repository.dart';

/// The chip-in's words that are put together from its parts (bday-3).
extension ChipInWords on AppLocalizations {
  /// The plan's Gift chip-in row's line (Builds 7): "Stand mixer · $140 of
  /// $220 · Jordan's organising", before and after the day. Over the
  /// target it reads "$240 of $220" (Decided 5).
  String chipInRowLineOf(ChipIn chipIn) {
    final paid = amount(chipIn.paidCents);
    final target = amount(chipIn.targetCents);
    return chipIn.youOrganise
        ? chipInRowLineYours(chipIn.gift, paid, target)
        : chipInRowLine(chipIn.gift, paid, target, chipIn.organiserName);
  }

  /// Who is organising, and the gift's site when it has a link: "Jordan's
  /// organising · example.com" (V2BdayChipIn).
  String chipInOrganiserLine(ChipIn chipIn) {
    final who = chipIn.youOrganise
        ? chipInYouOrganise
        : chipInOrganising(chipIn.organiserName);
    final link = chipInLinkOf(chipIn);
    return link == null ? who : chipInOrganisingWithLink(who, siteOf(link));
  }

  /// Under the amount in so far: "of $220 · $80 to go", or "of $220" once
  /// the target is reached or passed (Decided 5).
  String chipInOfLine(ChipIn chipIn) => chipIn.toGoCents == 0
      ? chipInOfReached(amount(chipIn.targetCents))
      : chipInOf(amount(chipIn.targetCents), amount(chipIn.toGoCents));

  /// The sheet's title: "Chip in for the stand mixer" (V2BdayChipInPay).
  String chipInPayTitleOf(ChipIn chipIn) =>
      chipInPayTitle(giftInSentence(chipIn.gift));

  /// What the server can't do, in words.
  String chipInProblemWords(ChipInProblem problem) => switch (problem) {
    ChipInProblem.notFound => chipInProblemNotFound,
    ChipInProblem.started => chipInProblemStarted,
    ChipInProblem.notOrganiser => chipInProblemNotOrganiser,
    ChipInProblem.othersPaid => chipInProblemOthersPaid,
    ChipInProblem.refused => chipInProblemRefused,
    ChipInProblem.unreachable => chipInProblemUnreachable(AppConfig.appName),
  };
}

/// [chipIn]'s link to open, with "https://" when it was typed without
/// one, or null when it has none or it isn't a web link: what a wish's
/// link has to be (`checkLink`), http or https with a site. Checked here
/// as well as in the form, as the server keeps the link as it was typed.
Uri? chipInLinkOf(ChipIn chipIn) => switch (checkLink(chipIn.link ?? '')) {
  GoodLink(:final url) => Uri.parse(url),
  BadLink() => null,
};

/// [gift] as it reads after "the" in a sentence: "Stand mixer" is "stand
/// mixer", as V2BdayChipInPay writes it. A gift whose second letter is a
/// capital, such as "iPad" or "LEGO set", or a single letter, stays as
/// typed.
String giftInSentence(String gift) {
  final letters = gift.runes.map(String.fromCharCode).toList();
  if (letters.length < 2) return gift;
  final second = letters[1];
  if (second.toLowerCase() != second) return gift;
  return letters.first.toLowerCase() + letters.skip(1).join();
}
