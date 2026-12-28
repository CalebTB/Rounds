import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/share/share_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/event_photo.dart';
import '../shared/photo_places.dart';
import '../viewer/photo_open_work.dart' show photoFileName;
import 'collage_drawing.dart';
import 'collage_flight.dart';
import 'collage_images.dart';
import 'collage_lay_page.dart';
import 'collage_layout.dart';
import 'collage_pick_page.dart';
import 'collage_picks.dart';
import 'collage_picture.dart';
import 'collage_writer.dart';

/// Making a collage, in its two pages: picking the photos
/// ([CollagePickPage]) and laying them out to share ([CollageLayPage]).
/// Back from the second returns to the first with the picks as they were.
///
/// Motion 58 · Making a collage: Next, and the picked photos glide from
/// the grid into the collage on Settle in `durationBase`, while the rest of
/// the grid fades and the collage's own page fades in, in `durationFast`.
/// Back plays it the other way. A photo whose tile isn't on screen fades
/// in its place. With Reduce Motion on the pages crossfade and nothing
/// moves.
///
/// Put a [PhotoPlacesScope] round it: the grid's tiles say where they are
/// there.
class CollageMaker extends ConsumerStatefulWidget {
  const CollageMaker({
    super.key,
    required this.photos,
    required this.words,
    required this.labelOf,
    required this.onCancel,
  });

  /// The event's photos, newest first.
  final List<EventPhoto> photos;
  final CollageWords words;
  final String Function(EventPhoto photo) labelOf;
  final VoidCallback onCancel;

  @override
  ConsumerState<CollageMaker> createState() => _CollageMakerState();
}

class _CollageMakerState extends ConsumerState<CollageMaker>
    with SingleTickerProviderStateMixin {
  final _picture = GlobalKey<CollagePictureState>();
  final _shareButton = GlobalKey();
  final _toastPlace = GlobalKey();
  final _grid = GlobalKey();

  /// Runs from 0 to 1 each time the page changes, whichever way.
  late final AnimationController _trip = AnimationController(
    vsync: this,
    value: 1,
    animationBehavior: ReduceMotion.behavior,
  );

  var _picks = const CollagePicks();
  var _layout = CollageLayout.grid;

  /// Whether the collage's page is the one showing, or coming in.
  bool _laying = false;

  /// Whether the page is on its way to changing.
  bool _going = false;

  /// The photos in the air, or null while they are where they belong.
  List<CollageWay>? _ways;

  /// The picture to share, while it is being made, which the button shows;
  /// and whether the share sheet has been asked for and hasn't closed.
  Object? _making;
  bool _sharing = false;

  @override
  void didUpdateWidget(CollageMaker old) {
    super.didUpdateWidget(old);
    if (old.photos == widget.photos) return;
    // One taken off the event leaves the collage too.
    _picks = _picks.among({for (final photo in widget.photos) photo.id});
    if (_picks.isEmpty && _laying) {
      _laying = false;
      _going = false;
      _making = null;
      _ways = null;
      _trip.value = 1;
    }
  }

  @override
  void dispose() {
    _trip.dispose();
    super.dispose();
  }

  void _tap(EventPhoto photo) {
    if (_going) return;
    unawaited(HapticFeedback.lightImpact());
    setState(() => _picks = _picks.tapped(photo.id));
  }

  /// The picked photos' ways between their tiles and [places], both seen
  /// from this widget's own corner.
  List<CollageWay> _waysTo(Map<String, CollagePiece> places) {
    final tiles = PhotoPlacesScope.maybeRead(context);
    final box = context.findRenderObject()! as RenderBox;
    final corner = -box.localToGlobal(Offset.zero);
    final grid = _grid.currentContext!.findRenderObject()! as RenderBox;
    final shown = grid.localToGlobal(Offset.zero) & grid.size;
    return [
      for (final (at, id) in _picks.ids.indexed)
        if (places[id]?.placed(corner, 1) case final place?)
          (
            id: id,
            number: at + 1,
            tile: switch (tiles?.of(id)) {
              final tile? when tile.overlaps(shown) => CollagePiece(
                box: tile.shift(corner),
              ),
              _ => place.showing(0),
            },
            place: place,
          ),
    ];
  }

  void _next() {
    if (_going || _picks.isEmpty) return;
    _go(laying: true);
  }

  void _back() {
    if (_going) return;
    // A picture still being made is given up on: one that waits for a
    // signal can't keep anyone here.
    _making = null;
    _go(laying: false);
  }

  /// Changes the page: the photos fly while the pages crossfade.
  void _go({required bool laying}) {
    final still = ReduceMotion.isOn(context);
    ToastHost.maybeOf(_toastPlace.currentContext ?? context)?.hide();
    setState(() {
      _going = true;
      _laying = laying;
      _ways = null;
      _trip
        ..duration = still
            ? MotionPlan.fade.duration
            : AppDurations.durationBase
        ..value = 0;
    });
    // The collage's page has to be laid out before its places are known.
    WidgetsBinding.instance.addPostFrameCallback((_) => _fly(still: still));
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _fly({required bool still}) async {
    if (!mounted || !_going) return;
    if (!still) {
      setState(() => _ways = _waysTo(_picture.currentState?.onScreen() ?? {}));
    }
    await _trip.forward().orCancel.catchError((Object _) {});
    if (!mounted) return;
    setState(() {
      _going = false;
      _ways = null;
    });
  }

  /// How much of the page coming in shows.
  double get _faded {
    final run = _trip.duration ?? AppDurations.durationFast;
    return AppEasing.easeSettle.transform(
      clampDouble(
        _trip.value *
            run.inMicroseconds /
            AppDurations.durationFast.inMicroseconds,
        0,
        1,
      ),
    );
  }

  List<EventPhoto> get _picked {
    final byId = {for (final photo in widget.photos) photo.id: photo};
    return [for (final id in _picks.ids) byId[id]!];
  }

  Future<void> _share() async {
    if (_making != null || _sharing || _going) return;
    final strings = AppLocalizations.of(context);
    final button = _shareButton.currentContext?.findRenderObject();
    final origin = button is RenderBox && button.hasSize
        ? button.localToGlobal(Offset.zero) & button.size
        : null;
    final making = Object();
    // Back gives up on it, whenever it is ready.
    bool givenUp() => !mounted || _making != making;
    setState(() => _making = making);
    Uint8List? jpeg;
    try {
      jpeg = await _made(givenUp);
    } on Exception {
      jpeg = null;
    }
    if (givenUp()) return;
    setState(() => _making = null);
    if (jpeg == null) return _sayFailed(strings);
    _sharing = true;
    try {
      await ref
          .read(shareSheetProvider)
          .sharePhoto(
            jpeg,
            name: photoFileName(strings.collageFileName(widget.words.title)),
            origin: origin,
          );
    } on Exception {
      if (mounted && _laying) _sayFailed(strings);
    } finally {
      _sharing = false;
    }
  }

  /// The finished collage's file, or null when a photo couldn't be read.
  Future<Uint8List?> _made(bool Function() givenUp) async {
    final picks = _picks;
    final photos = await Future.wait([
      for (final photo in _picked)
        ref.read(collageImageProvider(photo.path).future),
    ]);
    if (!mounted || givenUp()) return null;
    // One was taken off the event meanwhile: the collage without it.
    if (picks != _picks) return _made(givenUp);
    if (photos.isEmpty || photos.contains(null)) return null;
    return ref.read(collageWriterProvider)(
      layout: _layout,
      photos: photos.nonNulls.toList(),
      words: widget.words,
      font: DefaultTextStyle.of(context).style,
      direction: Directionality.of(context),
    );
  }

  void _sayFailed(AppLocalizations strings) {
    final place = _toastPlace.currentContext;
    if (place == null) return;
    ToastHost.maybeOf(place)?.show(
      AppToastMessage.problem(
        strings.collageFailed,
        onRetry: () {
          if (!mounted || !_laying) return;
          for (final photo in _picked) {
            final read = ref.read(collageImageProvider(photo.path));
            if (read.isLoading || read.value != null) continue;
            retryCollageImage(ref, photo.path);
          }
          unawaited(_share());
        },
      ),
    );
  }

  /// The picked photos' pictures: the small copies their tiles show, and
  /// the photos themselves over them once the collage's page is open.
  Map<String, ui.Image?> _images({required bool full}) => {
    for (final photo in _picked)
      photo.id:
          (full ? ref.watch(collageImageProvider(photo.path)).value : null) ??
          ref.watch(collageImageProvider(photo.smallPath)).value,
  };

  @override
  Widget build(BuildContext context) {
    final laid = _laying || _going;
    final images = _images(full: laid);
    final pick = CollagePickPage(
      gridKey: _grid,
      photos: widget.photos,
      picks: _picks,
      labelOf: widget.labelOf,
      onTap: _tap,
      onCancel: widget.onCancel,
      onNext: _picks.isEmpty ? null : _next,
    );
    final lay = !laid || _picks.isEmpty
        ? null
        : CollageLayPage(
            pictureKey: _picture,
            shareKey: _shareButton,
            toastKey: _toastPlace,
            layout: _layout,
            photos: [for (final id in _picks.ids) (id: id, image: images[id])],
            words: widget.words,
            photosAway: _ways != null,
            making: _making != null,
            onBack: _back,
            onLayout: (layout) => setState(() => _layout = layout),
            onShare: () => unawaited(_share()),
          );
    return PopScope(
      canPop: !_laying && !_going,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _laying) _back();
      },
      child: AnimatedBuilder(
        animation: _trip,
        builder: (context, _) {
          final faded = _faded;
          final layShown = _laying ? faded : 1 - faded;
          final ways = _ways;
          final glided = AppEasing.easeSettle.transform(_trip.value);
          return Stack(
            fit: StackFit.expand,
            children: [
              _page(shown: 1 - layShown, open: !_laying, child: pick),
              if (lay != null)
                _page(shown: layShown, open: _laying, child: lay),
              if (ways != null)
                CollageFlight(
                  ways: ways,
                  photos: images,
                  at: _laying ? glided : 1 - glided,
                  numbersShown: 1 - layShown,
                ),
            ],
          );
        },
      ),
    );
  }

  /// One of the two pages. The one that is away keeps its place, so the
  /// grid is where it was left and its tiles can still say where they are.
  Widget _page({
    required double shown,
    required bool open,
    required Widget child,
  }) => IgnorePointer(
    ignoring: !open || _going,
    child: ExcludeSemantics(
      excluding: !open,
      child: Opacity(opacity: shown, child: child),
    ),
  );
}
