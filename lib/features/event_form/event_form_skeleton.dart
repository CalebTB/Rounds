import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../photos/cover/event_cover_picture.dart';
import 'event_cover_row.dart';

/// Edit event while the event is read to fill it in (Loading README,
/// Skeleton): the form's parts as `fill` blocks in their places, shown
/// only once the wait passes the quiet start. Screen readers hear
/// "Loading the event" once. The blocks pulse together (`SkeletonPulse`).
///
/// Each block holds the size of its part as it is empty, laid out at the
/// phone's text size (`HeldPlace`), so the blocks grow and wrap where the
/// parts do. An event lands with its own name, day and time, which may
/// take more lines at large text sizes, so the form can land taller.
class EventFormSkeleton extends StatelessWidget {
  const EventFormSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          // As the form's own `PinnedActionBody` pads it.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            AppSpacing.space3,
            AppSpacing.space4,
            AppSpacing.space6,
          ),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMax,
                ),
                child: QuietStart(
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    label: strings.eventFormLoadingLabel,
                    child: ExcludeSemantics(child: _Parts(strings)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The form's parts, empty, each under a block, spaced as `EventFormView`
/// spaces them.
class _Parts extends StatelessWidget {
  const _Parts(this.strings);

  final AppLocalizations strings;

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    Widget row(String title, String value) => AppListRow(
      kind: AppListRowKind.setting,
      title: title,
      trailing: AppRowValue(value),
      onTap: _nothing,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Held(AppTextField(label: strings.eventFormNameLabel)),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: _Held(
            AppListGroup(
              children: [
                row(strings.eventFormDateLabel, strings.eventFormPickADay),
                row(strings.eventFormTimeLabel, strings.eventFormAddATime),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: _Held(
            AppSummaryField(
              label: strings.eventFormWhereLabel,
              title: null,
              detail: null,
              onTap: _nothing,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: _Held(AppTextField(label: strings.eventFormNoteLabel)),
        ),
        Padding(
          // The heading's line, then the switch's group, as
          // `AppListGroup` spaces them.
          padding: const EdgeInsets.only(top: AppSpacing.space5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space2,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: SkeletonText(
                  style: AppTextStyles.overline,
                  widthFactor: ComponentAmounts.skeletonDetailWidths.first,
                ),
              ),
              _Held(
                AppListGroup(
                  children: [
                    const EventCoverRow(
                      picture: CoverLayers(layers: []),
                      picked: false,
                      onChoose: _nothing,
                    ),
                    AppListRow(
                      kind: AppListRowKind.setting,
                      title: strings.eventFormBringList,
                      subtitle: strings.eventFormBringListNote,
                      trailing: AppSwitch(
                        value: false,
                        onChanged: null,
                        semanticLabel: strings.eventFormBringList,
                      ),
                    ),
                    AppListRow(
                      kind: AppListRowKind.setting,
                      title: strings.eventFormSecretSanta,
                      subtitle: strings.eventFormSecretSantaNote,
                      trailing: AppSwitch(
                        value: false,
                        onChanged: null,
                        semanticLabel: strings.eventFormSecretSanta,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [part] laid out at its size and not shown, with a `radius-md` block in
/// its place, the corners a field and a group have.
class _Held extends StatelessWidget {
  const _Held(this.part);

  final Widget part;

  @override
  Widget build(BuildContext context) {
    return HeldPlace(
      over: const SkeletonBlock(
        height: double.infinity,
        radius: AppRadii.radiusMd,
      ),
      child: part,
    );
  }
}
