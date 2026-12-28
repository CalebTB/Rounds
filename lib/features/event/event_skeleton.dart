import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import '../photos/event/event_pages.dart';
import '../photos/event/event_photos_states.dart';

/// The event page on its first load (Loading README, Skeleton): its shape
/// in `fill` blocks, laid out as `EventPage` lays out MvpEvent. The title's
/// line; the day and time, where (a place over an address) and the host,
/// each with its icon's square; Who's coming with its heading held, four
/// faces and the counts' line; and the RSVP's track, held at its real size,
/// which stacks its answers at the larger text sizes as the real one does.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading"
/// once. Its blocks pulse together (`SkeletonPulse`).
///
/// An event opened on its Photos page ([onPhotos], photos-1) loads in
/// that page's shape instead: the title's line, the switch, and the
/// photos' squares (V2PhotosLoading).
class EventSkeleton extends StatelessWidget {
  const EventSkeleton({super.key, this.onPhotos = false, this.cover});

  /// Whether the event opens on Photos.
  final bool onPhotos;

  /// The event's cover, which is known before the event is: it shows at
  /// once at the top, with the rest under it (photos-2).
  final Widget? cover;

  List<Widget> _cover(BuildContext context) {
    final cover = this.cover;
    if (cover == null) return const [];
    return [
      SizedBox(height: EventPages.coverHeightOf(context), child: cover),
      const SizedBox(height: EventPages.coverGap),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    if (onPhotos) {
      return ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.space6),
        children: [
          ..._cover(context),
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
                          AppSpacing.space3,
                        ),
                        child: SkeletonText(
                          style: AppTextStyles.title1,
                          widthFactor: titles.first,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.only(bottom: AppSpacing.space3),
                        child: SkeletonBlock(
                          height:
                              ComponentAmounts.viewSwitchSegmentMin +
                              ComponentAmounts.viewSwitchInset * 2,
                          radius: AppRadii.radiusSm,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Heard once, above.
          const ExcludeSemantics(child: EventPhotosLoading()),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ..._cover(context),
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
                        AppSpacing.space3,
                      ),
                      child: SkeletonText(
                        style: AppTextStyles.title1,
                        widthFactor: titles.first,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.space1,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space2,
                        children: [
                          _SkeletonLine(widths: [details.last]),
                          _SkeletonLine(widths: [titles.last, details.first]),
                          _SkeletonLine(widths: [details.first]),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.space4),
                      child: _SkeletonWhosComing(),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space3),
                      child: HeldPlace(
                        over: const SkeletonBlock(
                          height: double.infinity,
                          radius: AppRadii.radiusMd,
                        ),
                        child: AppChoice<RsvpResponse>(
                          semanticLabel: strings.eventRsvpLabel,
                          picked: null,
                          onPicked: (_) {},
                          options: [
                            AppChoiceOption(
                              value: RsvpResponse.going,
                              label: strings.eventRsvpGoing,
                            ),
                            AppChoiceOption(
                              value: RsvpResponse.maybe,
                              label: strings.eventRsvpMaybe,
                            ),
                            AppChoiceOption(
                              value: RsvpResponse.no,
                              label: strings.eventRsvpCantGo,
                            ),
                          ],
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

/// A details line on its way: the icon's square, then a block for each
/// line of words, the first `callout` and any next one `footnote`, as the
/// place over its address.
class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.widths});

  final List<double> widths;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: widths.length > 1
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      spacing: AppSpacing.space3,
      children: [
        const SkeletonBlock(height: AppSizes.iconSm, width: AppSizes.iconSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < widths.length; i++)
                SkeletonText(
                  style: i == 0
                      ? AppTextStyles.callout
                      : AppTextStyles.footnote,
                  widthFactor: widths[i],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Who's coming on its way: the card, its heading held under a block as
/// wide as it, a stack of four faces and, at the end of the row, the
/// counts' line held at the board's counts' size.
class _SkeletonWhosComing extends StatelessWidget {
  const _SkeletonWhosComing();

  @override
  Widget build(BuildContext context) {
    const face = AvatarSize.sm;
    final overlap = AppAvatarStack.overlapFor(face);
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: HeldPlace(
              over: const Align(
                alignment: AlignmentDirectional.topStart,
                child: SkeletonText(
                  style: AppTextStyles.headline,
                  widthFactor: 1,
                ),
              ),
              child: Text(
                AppLocalizations.of(context).eventWhosComing,
                style: AppTextStyles.headline,
              ),
            ),
          ),
          // Laid out as Who's coming's row is: the faces at the start, the
          // counts at the end, under the faces once they don't fit beside
          // them. The counts hold the board's own at their real size.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: AppSpacing.space2,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: AppSpacing.space3,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < AppAvatarStack.shown; i++)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: i == AppAvatarStack.shown - 1
                            ? 1
                            : (face.box - overlap) / face.box,
                        child: const SkeletonBlock.circle(
                          size: AppSizes.avatarSm,
                        ),
                      ),
                  ],
                ),
              ),
              HeldPlace(
                over: const Align(
                  alignment: AlignmentDirectional.topStart,
                  child: SkeletonText(
                    style: AppTextStyles.footnote,
                    widthFactor: 1,
                  ),
                ),
                child: Text(
                  AppLocalizations.of(context).eventCounts(8, 1, 1),
                  style: AppTextStyles.footnote,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
