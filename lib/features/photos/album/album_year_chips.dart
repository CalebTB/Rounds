import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The jump by year over the album (V2Album, V2AlbumYear): one pill for
/// each of [years], newest first, `space-2` apart and `space-1` over the
/// list; the year the list is at is `plum` with `on-plum` words, the rest
/// `fill` with `text`. A tap calls [onPicked], and the album glides there
/// (Motion 56).
///
/// The fill moves from one pill to the other as a fade in `durationFast`
/// (Motion 56, "A year chip fills"), which is the fast crossfade with
/// Reduce Motion on too. With more years than fit, the row scrolls
/// sideways, edge to edge, and keeps the filled one in view.
class AlbumYearChips extends StatefulWidget {
  const AlbumYearChips({
    super.key,
    required this.years,
    required this.picked,
    required this.onPicked,
  });

  final List<int> years;
  final int picked;
  final ValueChanged<int> onPicked;

  @override
  State<AlbumYearChips> createState() => _AlbumYearChipsState();
}

class _AlbumYearChipsState extends State<AlbumYearChips> {
  /// `Scrollable.ensureVisible`'s alignment for the middle of the row.
  static const _middle = 0.5;

  final _chips = <int, GlobalKey>{};

  GlobalKey _keyOf(int year) => _chips.putIfAbsent(year, GlobalKey.new);

  @override
  void didUpdateWidget(AlbumYearChips old) {
    super.didUpdateWidget(old);
    _chips.removeWhere((year, _) => !widget.years.contains(year));
    if (old.picked == widget.picked) return;
    // Once the row has laid out with the new fill, bring it into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _chips[widget.picked]?.currentContext;
      if (!mounted || chip == null) return;
      final move = ReduceMotion.plan(
        context,
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
      );
      // The filled pill goes to the middle of the row, as far as the row
      // can scroll.
      unawaited(
        Scrollable.ensureVisible(
          chip,
          alignment: _middle,
          duration: move.moves ? move.duration : Duration.zero,
          curve: move.curve,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: AppLocalizations.of(context).photosAlbumYearsLabel,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space1),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              for (final year in widget.years)
                _YearChip(
                  key: _keyOf(year),
                  year: year,
                  picked: year == widget.picked,
                  onTap: () => widget.onPicked(year),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One year's pill: at least `button-sm` tall, `space-4` at the sides, its
/// year in `label`. It takes taps from a `tap-min` square (`TapSlop`).
class _YearChip extends StatelessWidget {
  const _YearChip({
    super.key,
    required this.year,
    required this.picked,
    required this.onTap,
  });

  final int year;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TapSlop(
      child: Pressable(
        onTap: onTap,
        selected: picked,
        child: KeptTween<double>(
          tween: Tween(end: picked ? 1 : 0),
          duration: AppDurations.durationFast,
          curve: AppEasing.easeSettle,
          builder: (context, filled, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(c.fill, c.plum, filled),
              borderRadius: BorderRadius.circular(AppRadii.radiusPill),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.buttonSm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space4,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    '$year',
                    maxLines: 1,
                    softWrap: false,
                    style: AppTextStyles.label.copyWith(
                      color: Color.lerp(c.text, c.onPlum, filled),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
