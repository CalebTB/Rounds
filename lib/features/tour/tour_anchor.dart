import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The real controls the tour can point at, one per stop (tour-1, "The
/// pick"). Each is wrapped exactly once in `lib/` by a [TourAnchor]; the
/// tour check (`scripts/check_tour.py`) holds that.
enum TourAnchorId {
  /// The group selector, the pill on the top bar.
  groupSelector,

  /// The bell on the top bar.
  bell,

  /// The top bar's New event.
  newEvent,

  /// The first Coming up row on Home still showing Reply.
  homeReply,

  /// The tab bar's Events item.
  tabEvents,

  /// The tab bar's Crew item.
  tabCrew,

  /// The crew chat card, under the group card on the Crew tab.
  crewChat,

  /// The Circles section on the Crew tab: its tiles and New circle.
  crewCircles,

  /// The tab bar's Money item.
  tabMoney,
}

/// Where the tour's controls are, as their [TourAnchor]s are built.
///
/// One for the life of the app (`tourAnchorsProvider`). An anchor that is
/// built more than once, such as on a tab kept alive behind another, is
/// held once per place; [find] gives the one on show.
class TourAnchors {
  final _places = <TourAnchorId, List<_Place>>{};

  void _add(TourAnchorId id, _Place place) => (_places[id] ??= []).add(place);

  void _remove(TourAnchorId id, _Place place) {
    final places = _places[id];
    if (places == null) return;
    places.remove(place);
    if (places.isEmpty) _places.remove(id);
  }

  /// The anchor [id] where it is on show now: built, laid out and on a
  /// screen that is ticking (not a tab kept behind another). Null when the
  /// control isn't on screen, so the tour skips its stop.
  BuildContext? find(TourAnchorId id) {
    for (final place in _places[id] ?? const <_Place>[]) {
      final context = place.context;
      final box = context.findRenderObject();
      if (place.onStage &&
          context.mounted &&
          box is RenderBox &&
          box.attached &&
          box.hasSize) {
        return context;
      }
    }
    return null;
  }

  /// The anchor [id]'s rectangle in global coordinates, or null when
  /// [find] finds none.
  Rect? placeOf(TourAnchorId id) {
    final box = find(id)?.findRenderObject();
    if (box is! RenderBox) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}

/// The app's one [TourAnchors].
final tourAnchorsProvider = Provider<TourAnchors>((ref) => TourAnchors());

/// Tells the tour where one real control is. It draws nothing: [child] is
/// built as it is, and its place is held under [id] while it is built.
///
/// Adding a stop is a list entry, two strings and one of these round the
/// control; removing one deletes the three (tour-1, Builds 8).
class TourAnchor extends ConsumerStatefulWidget {
  const TourAnchor({required this.id, required this.child, super.key});

  final TourAnchorId id;
  final Widget child;

  @override
  ConsumerState<TourAnchor> createState() => _TourAnchorState();
}

class _TourAnchorState extends ConsumerState<TourAnchor> implements _Place {
  late final TourAnchors _anchors = ref.read(tourAnchorsProvider);

  @override
  bool onStage = true;

  @override
  void initState() {
    super.initState();
    _anchors._add(widget.id, this);
  }

  @override
  void didUpdateWidget(TourAnchor old) {
    super.didUpdateWidget(old);
    if (old.id == widget.id) return;
    _anchors
      .._remove(old.id, this)
      .._add(widget.id, this);
  }

  @override
  void dispose() {
    _anchors._remove(widget.id, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    onStage = TickerMode.valuesOf(context).enabled;
    return widget.child;
  }
}

/// One built anchor, as [TourAnchors] holds it.
abstract interface class _Place {
  BuildContext get context;
  bool get onStage;
}
