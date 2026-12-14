import '../../l10n/generated/app_localizations.dart';
import 'headcount.dart';

/// How a headcount's answers read (V2HeadcountCard).
extension HeadcountAnswerWords on AppLocalizations {
  /// "In", "Maybe" or "Out".
  String headcountAnswer(HeadcountAnswer answer) => switch (answer) {
    HeadcountAnswer.yes => headcountIn,
    HeadcountAnswer.maybe => headcountMaybe,
    HeadcountAnswer.no => headcountOut,
  };
}
