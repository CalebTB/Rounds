import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/santa_answer.dart';

/// The Secret Santa screen on its first load (Loading README, Skeleton):
/// its tallest common shape, before the draw (MvpSanta), in `fill`
/// blocks. The title held at its real size and the line under it; "Are
/// you in?" with its heading, its two lines of explainer and the choice's
/// track held at their real size, which stacks its answers at the larger
/// text sizes as the real one does; and the who's in row, four faces
/// beside two lines.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once. Its blocks pulse together (`SkeletonPulse`).
class SantaSkeleton extends StatelessWidget {
  const SantaSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const details = ComponentAmounts.skeletonDetailWidths;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        QuietStart(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: strings.loadingLabel,
            child: ExcludeSemantics(
              child: ContentMargins(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space1,
                        AppSpacing.space2,
                        AppSpacing.space1,
                        AppSpacing.space4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space1,
                        children: [
                          _Held(
                            text: strings.santaTitle,
                            style: AppTextStyles.title1,
                          ),
                          SkeletonText(
                            style: AppTextStyles.callout,
                            widthFactor: details.last,
                          ),
                        ],
                      ),
                    ),
                    AppCard(
                      kind: AppCardKind.section,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space3,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Held(
                                text: strings.santaAskTitle,
                                style: AppTextStyles.headline,
                              ),
                              HeldPlace(
                                over: const SkeletonBlock(
                                  height: double.infinity,
                                  radius: AppRadii.radiusXs,
                                ),
                                child: Text(
                                  strings.santaAskExplainer(strings.santaTitle),
                                  style: AppTextStyles.footnote,
                                ),
                              ),
                            ],
                          ),
                          HeldPlace(
                            over: const SkeletonBlock(
                              height: double.infinity,
                              radius: AppRadii.radiusMd,
                            ),
                            child: AppChoice<SantaAnswer>(
                              semanticLabel: strings.santaAskTitle,
                              inCard: true,
                              picked: null,
                              onPicked: (_) {},
                              options: [
                                AppChoiceOption(
                                  value: SantaAnswer.joined,
                                  label: strings.santaAnswerIn,
                                ),
                                AppChoiceOption(
                                  value: SantaAnswer.notThisYear,
                                  label: strings.santaAnswerOut,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space3),
                      child: SkeletonList(
                        rows: 1,
                        avatars: true,
                        details: true,
                        holds: AppListRow(
                          title: strings.santaInSoFar(6),
                          subtitle: strings.santaWaitingYouAndOne(
                            strings.santaTitle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// [text] in [style], laid out unseen under a block as wide as its first
/// line, so the block holds its real size.
class _Held extends StatelessWidget {
  const _Held({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return HeldPlace(
      over: Align(
        alignment: AlignmentDirectional.topStart,
        child: SkeletonText(style: style, widthFactor: 1),
      ),
      child: Text(text, style: style),
    );
  }
}
