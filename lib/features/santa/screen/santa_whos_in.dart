import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/santa_detail.dart';
import 'santa_people.dart';
import 'santa_words.dart';

/// Who's in so far (MvpSanta): one row in a `surface` group, the faces of
/// those who said "I'm in", yours first, then "6 in so far" in
/// `body-strong` and who hasn't answered in `footnote`, `text-muted`:
/// "You and Alex haven't answered." Once the words wouldn't fit beside the
/// faces, at a large text size, the faces go over them rather than a word
/// breaking or the line being cut.
class SantaWhosIn extends StatelessWidget {
  const SantaWhosIn({super.key, required this.detail, required this.people});

  final SantaDetail detail;
  final SantaPeople people;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final me = detail.personId;
    final joined = detail.joinedIds;
    final faces = people.facesOf([
      if (joined.contains(me)) me,
      for (final id in joined)
        if (id != me) id,
    ]);
    final unanswered = detail.unansweredIds;
    final inSoFar = strings.santaInSoFar(joined.length);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(inSoFar, style: AppTextStyles.bodyStrong.copyWith(color: c.text)),
        Text(
          strings.santaWaiting(
            youHaveNot: unanswered.contains(me),
            others: [
              for (final id in unanswered)
                if (id != me) ?people.nameOf(id),
            ],
          ),
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ],
    );
    return AppListGroup(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space2,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              child: faces.isEmpty
                  ? words
                  : TextAndEnd(
                      text: words,
                      end: AppAvatarStack(
                        people: faces,
                        semanticLabel: inSoFar,
                      ),
                      endLeads: true,
                      endMaxShare: null,
                      underGap: AppSpacing.space2,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
