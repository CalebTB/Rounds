import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../shared/photo_grid.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_photo_entries.dart';
import 'event_photo_entry_tile.dart';

/// The photos of an event's Photos page (V2PhotosAll): edge to edge,
/// three in a row, nearly touching, inside the page's scroll
/// (`SliverPhotoGrid`).
///
/// Motion 54 · Photos arrive: when photos land, "the others make room"
/// on Settle in `durationBase`, each sliding from where it was, and "each
/// new one pops in" on Pop in `durationFast`, one after another a
/// `durationStagger` apart, in the order [fresh] gives them. With Reduce
/// Motion on nothing slides or pops: the new ones fade in, and a photo
/// whose place changed fades in there (Motion 55 · Save, menu and remove,
/// "the grid crossfades").
class EventPhotosGrid extends StatelessWidget {
  const EventPhotosGrid({
    super.key,
    required this.entries,
    required this.fresh,
    required this.online,
    required this.labelOf,
    required this.onFailedTap,
    this.marksCover = false,
  });

  final List<EventPhotoEntry> entries;

  /// The tiles that are new this time, by their key, with their turn to
  /// pop in, from 0.
  final Map<String, int> fresh;
  final bool online;

  /// What a screen reader says for a photo everyone sees.
  final String Function(EventPhotoEntry entry) labelOf;
  final ValueChanged<String> onFailedTap;

  /// Whether the event's cover says so on its tile.
  final bool marksCover;

  @override
  Widget build(BuildContext context) {
    final places = {for (var i = 0; i < entries.length; i++) entries[i].key: i};
    return SliverPhotoGrid(
      count: entries.length,
      indexOfKey: (key) => key is ValueKey<String> ? places[key.value] : null,
      tile: (context, index) {
        final entry = entries[index];
        return _Placed(
          key: ValueKey(entry.key),
          index: index,
          popTurn: fresh[entry.key],
          child: EventPhotoEntryTile(
            entry: entry,
            online: online,
            label: labelOf(entry),
            onFailedTap: onFailedTap,
            marksCover: marksCover,
          ),
        );
      },
    );
  }
}

/// A tile in its place in the grid: sliding there from the place it had,
/// and popping in when it is new.
class _Placed extends StatefulWidget {
  const _Placed({
    super.key,
    required this.index,
    required this.popTurn,
    required this.child,
  });

  final int index;
  final int? popTurn;
  final Widget child;

  @override
  State<_Placed> createState() => _PlacedState();
}

class _PlacedState extends State<_Placed> with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase,
    value: 1,
    animationBehavior: ReduceMotion.behavior,
  );
  late final AnimationController _pop;
  late final Animation<double> _popped;

  /// With Reduce Motion on, a tile that changed place fades in there over
  /// the fast crossfade instead of sliding.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: MotionPlan.fade.duration,
    value: 1,
    animationBehavior: ReduceMotion.behavior,
  );

  /// Where the slide starts, in tiles across and down from its place.
  Offset _from = Offset.zero;

  double get _left => 1 - AppEasing.easeSettle.transform(_move.value);

  @override
  void initState() {
    super.initState();
    final turn = widget.popTurn;
    final wait = AppDurations.durationStagger * (turn ?? 0);
    final length = wait + AppDurations.durationFast;
    _pop = AnimationController(
      vsync: this,
      duration: length,
      value: turn == null ? 1 : 0,
      animationBehavior: ReduceMotion.behavior,
    );
    _popped = CurvedAnimation(
      parent: _pop,
      curve: Interval(
        wait.inMicroseconds / length.inMicroseconds,
        1,
        curve: AppEasing.easePop,
      ),
    );
    if (turn != null) _pop.forward();
  }

  @override
  void didUpdateWidget(_Placed old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    if (ReduceMotion.isOn(context)) {
      _fade.forward(from: 0);
      return;
    }
    const columns = PhotoAmounts.columns;
    final moved = Offset(
      (old.index % columns - widget.index % columns).toDouble(),
      (old.index ~/ columns - widget.index ~/ columns).toDouble(),
    );
    _from = _from * _left + moved;
    _move.forward(from: 0);
  }

  @override
  void dispose() {
    _move.dispose();
    _pop.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final step = constraints.maxWidth + PhotoAmounts.pageGap;
        return AnimatedBuilder(
          animation: Listenable.merge([_move, _popped, _fade]),
          child: widget.child,
          builder: (context, child) {
            final popped = _popped.value;
            final faded = MotionPlan.fade.curve.transform(_fade.value);
            return Transform.translate(
              offset: _from * _left * step,
              child: Opacity(
                opacity: (popped * faded).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: still
                      ? 1
                      : EventPagesAmounts.popFrom +
                            (1 - EventPagesAmounts.popFrom) * popped,
                  child: child,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
