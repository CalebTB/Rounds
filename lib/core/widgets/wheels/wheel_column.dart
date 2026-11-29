import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPicker, FixedExtentScrollController;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'wheel_popup.dart';

/// One row of a wheel column: the words it shows, and what a screen reader
/// says for it. They are the same but for a blank row, such as a
/// birthday's "No year".
@immutable
class WheelRow {
  const WheelRow(this.shown, {String? said}) : said = said ?? shown;

  final String shown;
  final String said;

  @override
  bool operator ==(Object other) =>
      other is WheelRow && other.shown == shown && other.said == said;

  @override
  int get hashCode => Object.hash(shown, said);
}

/// One column of an iPhone wheel, such as the date wheel's Day: the
/// phone's own wheel, in `body` and `text`, a row a tap target tall at the
/// wheel's text size. It reports each row it turns to, as it turns.
///
/// It is as wide as the widest of [holds], every word it can ever show,
/// so it keeps its width while its rows change.
///
/// A screen reader hears it as one control, its [label] and the row it
/// shows, turned a row at a time by swiping up or down. With [focused] it
/// takes the focus when the wheel opens and is read first.
///
/// When [selected] changes to a row it isn't showing, such as the day
/// settling on the 30th as the month turns to April, it turns there itself.
///
/// It builds its rows and the words it holds its width with only when
/// they change: a turn that changes only [selected] redraws what a screen
/// reader hears, not the wheel.
class WheelColumn extends StatefulWidget {
  const WheelColumn({
    super.key,
    required this.label,
    required this.rows,
    required this.holds,
    required this.selected,
    required this.onSelected,
    this.focused = false,
  });

  final String label;
  final List<WheelRow> rows;
  final List<String> holds;

  /// The index in [rows] of the row picked.
  final int selected;
  final ValueChanged<int> onSelected;
  final bool focused;

  @override
  State<WheelColumn> createState() => _WheelColumnState();
}

class _WheelColumnState extends State<WheelColumn> {
  late final FixedExtentScrollController _wheel = FixedExtentScrollController(
    initialItem: widget.selected,
  );

  /// The wheel and the held width as last built, and what they were built
  /// from, kept while none of it changes.
  Widget? _picker;
  Widget? _width;
  List<WheelRow>? _builtRows;
  List<String>? _builtHolds;
  TextStyle? _builtStyle;
  double? _builtExtent;

  static bool _same<T>(List<T>? built, List<T> now) =>
      identical(built, now) || listEquals(built, now);

  @override
  void didUpdateWidget(WheelColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // After the frame that lays out the new rows, so there is a row to
    // turn to. A column the finger is turning is already there.
    if (widget.selected != oldWidget.selected ||
        !_same(oldWidget.rows, widget.rows)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _turnToSelected());
    }
  }

  void _turnToSelected() {
    if (!mounted || !_wheel.hasClients) return;
    if (_wheel.selectedItem != widget.selected) {
      _wheel.jumpToItem(widget.selected);
    }
  }

  void _turned(int index) {
    if (index >= 0 && index < widget.rows.length) widget.onSelected(index);
  }

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  /// The width: the widest word, held and not drawn.
  Widget _buildWidth(TextStyle style) => Visibility(
    visible: false,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
      child: DefaultTextStyle(
        style: style,
        child: Stack(
          children: [
            for (final word in widget.holds)
              Text(word, maxLines: 1, softWrap: false),
          ],
        ),
      ),
    ),
  );

  Widget _buildPicker(TextStyle style, double extent) => CupertinoPicker(
    scrollController: _wheel,
    itemExtent: extent,
    // One band across the whole wheel marks the rows picked
    // (WheelColumns), as iPhone's own wheels draw it.
    selectionOverlay: null,
    onSelectedItemChanged: _turned,
    children: [
      for (final row in widget.rows)
        Center(
          child: DefaultTextStyle(
            style: style,
            child: Text(row.shown, maxLines: 1, softWrap: false),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final at = widget.selected;
    // The picker sets its own text style (a display face, tighter
    // letters) under its rows. They take this one instead, the one their
    // width is held in: `body` in `text`, in the phone's own font.
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(AppTextStyles.body.copyWith(color: context.colors.text));
    final extent = wheelRowExtent(context);
    final styleChanged = style != _builtStyle;
    if (styleChanged || !_same(_builtHolds, widget.holds)) {
      _width = _buildWidth(style);
      _builtHolds = widget.holds;
    }
    if (styleChanged || extent != _builtExtent || !_same(_builtRows, rows)) {
      _picker = _buildPicker(style, extent);
      _builtRows = rows;
      _builtExtent = extent;
    }
    _builtStyle = style;
    final hasNext = at + 1 < rows.length;
    final hasPrevious = at > 0;
    return Semantics(
      container: true,
      label: widget.label,
      value: rows[at].said,
      increasedValue: hasNext ? rows[at + 1].said : null,
      decreasedValue: hasPrevious ? rows[at - 1].said : null,
      onIncrease: hasNext ? () => _wheel.jumpToItem(at + 1) : null,
      onDecrease: hasPrevious ? () => _wheel.jumpToItem(at - 1) : null,
      sortKey: OrdinalSortKey(widget.focused ? 0 : 1),
      child: Focus(
        autofocus: widget.focused,
        child: ExcludeSemantics(
          child: Stack(
            children: [
              _width!,
              Positioned.fill(child: _picker!),
            ],
          ),
        ),
      ),
    );
  }
}
