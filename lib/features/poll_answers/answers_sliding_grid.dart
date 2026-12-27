import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answers_grid.dart';
import 'answers_grid_row.dart';
import 'answers_name.dart';
import 'answers_slide.dart';

/// The grid of a poll with more days than fit across (V2DaysTenGrid): the
/// names stay put and the days slide.
class SlidingAnswersGrid extends StatelessWidget {
  const SlidingAnswersGrid({super.key, required this.grid, required this.fits});

  final AnswersGrid grid;

  /// How many days fit across without sliding.
  final int fits;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final table = grid.table;
    final phone = MediaQuery.textScalerOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.space4,
          top: AppSpacing.space3,
          bottom: AppSpacing.space3,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The room a grid that fits has: `space-4` at its end too.
            final room = constraints.maxWidth - AppSpacing.space4;
            final fit =
                (room - AppSizes.dateTile * 2 - AppSpacing.space2 * fits) /
                fits;
            // A column as wide as it is when the most days fit, growing
            // with the text, and the names in what that leaves, growing
            // too, up to half the card.
            final narrow = math.max(0.0, math.min(AppSizes.dateTile, fit));
            final column = phone.scale(narrow);
            final left = room - fits * (narrow + AppSpacing.space2);
            final lead = math.min(
              phone.scale(left),
              math.max(left, room / 2 - AppSpacing.space4),
            );
            final words = [
              for (final person in table.people)
                AnswersName.wordsFor(strings, person),
            ];
            final besideFace = AnswersName.namesScaler(
              context,
              names: words,
              room: lead - AppSizes.avatarXs - AppSpacing.space2,
            );
            // Names that don't fit beside a face give it up first.
            final faces = besideFace == phone;
            final names = faces
                ? besideFace
                : AnswersName.namesScaler(context, names: words, room: lead);
            final time = faces
                ? grid.timeLine
                : grid.timeAlone ?? grid.timeLine;
            return AnswersSlide(
              step: column + AppSpacing.space2,
              builder: (context, slide) {
                Widget row(
                  Widget name,
                  List<Widget> cells, {
                  bool line = true,
                  bool head = false,
                }) => AnswersGridRow(
                  lead: name,
                  cells: cells,
                  column: column,
                  line: line,
                  head: head,
                  days: slide,
                  leadWidth: lead,
                );
                return Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        row(
                          time == null
                              ? const SizedBox.shrink()
                              : WidestWordFits(
                                  child: Text(
                                    time,
                                    style: AppTextStyles.footnote.copyWith(
                                      color: c.textMuted,
                                    ),
                                  ),
                                ),
                          grid.dayTiles(strings),
                          line: false,
                          head: true,
                        ),
                        for (final (i, person) in table.people.indexed)
                          row(
                            AnswersName(
                              person: person,
                              scaler: names,
                              face: faces,
                            ),
                            grid.marks(person),
                            line: i > 0,
                          ),
                        row(
                          WidestWordFits(
                            child: Text(
                              faces
                                  ? strings.pollAnswersTotal
                                  : strings.pollAnswersCan,
                              style: AppTextStyles.calloutStrong.copyWith(
                                color: c.text,
                              ),
                            ),
                          ),
                          grid.totals(),
                        ),
                      ],
                    ),
                    PositionedDirectional(
                      start: lead,
                      end: 0,
                      top: 0,
                      bottom: 0,
                      child: _MoreDaysFade(
                        days: slide,
                        // A column and its gap, whatever the text size.
                        width: narrow + AppSpacing.space2,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Over the days of a grid that slides: they fade into the card over
/// [width] at each side more of them wait on, by as much as is left to
/// slide that way, so nothing fades at the start's own edge or at the
/// end's (V2DaysTenGrid, V2DaysTenGridEnd). It takes no touches.
class _MoreDaysFade extends StatefulWidget {
  const _MoreDaysFade({required this.days, required this.width});

  final ViewportOffset days;
  final double width;

  @override
  State<_MoreDaysFade> createState() => _MoreDaysFadeState();
}

class _MoreDaysFadeState extends State<_MoreDaysFade> {
  /// Whether it has looked again for the days' size since it was built.
  bool _looked = false;

  @override
  void didUpdateWidget(_MoreDaysFade old) {
    super.didUpdateWidget(old);
    _looked = false;
  }

  /// The days have no size until their first frame is laid out, and say
  /// nothing when they get one: this looks again once that frame is done,
  /// so the fade is there before the first slide.
  void _lookAgain() {
    if (_looked) return;
    _looked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final card = context.colors.surface;
    final clear = card.withValues(alpha: 0);
    final width = widget.width;
    final days = widget.days;
    Widget fade({required bool atStart, required double left}) => Flexible(
      child: Opacity(
        opacity: width <= 0 ? 0 : (left / width).clamp(0.0, 1.0),
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: atStart ? [card, clear] : [clear, card],
              ),
            ),
          ),
        ),
      ),
    );
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: days,
        builder: (context, _) {
          // Nothing is left to slide until the days are laid out.
          final at = switch (days) {
            final ScrollPosition at
                when at.hasPixels && at.hasContentDimensions =>
              at,
            _ => null,
          };
          if (at == null) _lookAgain();
          final before = at == null ? 0.0 : at.pixels - at.minScrollExtent;
          final after = at == null ? 0.0 : at.maxScrollExtent - at.pixels;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              fade(atStart: true, left: before),
              fade(atStart: false, left: after),
            ],
          );
        },
      ),
    );
  }
}
