import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/time_zone_provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/photo_save/photo_save_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_when_words.dart';
import '../cover/cover_place.dart';
import '../cover/event_covers.dart';
import '../data/event_photo.dart';
import '../data/photo_reads.dart';
import '../data/photos_pass.dart';
import '../shared/photo_places.dart';
import 'photo_flight.dart';
import 'photo_menu_sheet.dart';
import 'photo_open_bars.dart';
import 'photo_open_work.dart';
import 'photo_opening.dart';
import 'photo_pager.dart';
import 'photo_people.dart';
import 'photo_picture.dart';
import 'photo_save_off_sheet.dart';
import 'photo_stage.dart';

/// One photo open among its event's (V2PhotoOpen): the photo in the room
/// between the bar over it and who added it, Save and Share under it,
/// all on the dark ground.
///
/// It opens out of its tile and closes back into the tile of the photo
/// it is on (Motion 53): Close, the phone's back, or a pull down, which
/// the photo follows and then carries on from, home, in one move. A swipe
/// goes to the next photo; a pinch or a double tap zooms; one tap hides
/// and shows the controls. Save, Share and the menu's Remove and Report
/// are Motion 55's.
///
/// The screen draws its own way in and out from its route's run, so the
/// route adds no transition of its own.
class PhotoViewerView extends ConsumerStatefulWidget {
  const PhotoViewerView({
    super.key,
    required this.eventId,
    required this.photos,
    required this.listed,
    required this.startId,
    required this.places,
    required this.tileGround,
    this.coverPlace,
  });

  final String eventId;

  /// The event's photos, or only the one the tile handed over while they
  /// are read ([listed] false).
  final List<EventPhoto> photos;
  final bool listed;

  /// The photo it opens on.
  final String startId;

  /// Where the tiles are on the screen under, or null with none.
  final PhotoPlaces? places;

  /// What covers the open photo's tile on the screen under while it is
  /// open: a tile's own empty ground, in that screen's theme.
  final Color tileGround;

  /// Where the event's cover goes on the screen under, or null where it
  /// doesn't show.
  final CoverPlace? coverPlace;

  @override
  ConsumerState<PhotoViewerView> createState() => _PhotoViewerViewState();
}

enum _Layer { tile, ground, pages, flight, controls, toasts }

class _PhotoViewerViewState extends ConsumerState<PhotoViewerView>
    with TickerProviderStateMixin {
  late List<EventPhoto> _photos = widget.photos;
  late String _currentId = widget.startId;
  PhotoPeople _people = const PhotoPeople(me: null);

  Animation<double> _run = kAlwaysCompleteAnimation;
  late final AnimationController _back = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
  )..addStatusListener(_backTurned);
  late final AnimationController _controls = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
  );

  final _toastPlace = GlobalKey();
  final _shareKey = GlobalKey();
  final _saved = <String>{};

  bool _bare = false;
  bool _zoomed = false;
  bool _working = false;
  bool _controlsShow = false;

  /// The photo being removed or reported, so its going isn't taken for
  /// someone else's doing.
  String? _acting;

  Offset? _pull;
  Offset _pullFrom = Offset.zero;
  VelocityTracker? _speed;
  ({Rect box, double dim})? _letGo;
  PhotoLeaving? _leaving;
  PhotoLanding? _landing;

  double _top = 0;
  double _footer = 0;
  double _topSeen = 0;
  double _footerSeen = 0;
  bool _measuring = false;
  Rect _full = Rect.zero;
  Rect? _tile;

  /// Where a photo just made the cover is going, in place of its tile.
  Rect? _coverBox;

  @override
  void initState() {
    super.initState();
    _take();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    if (!identical(run, _run)) {
      _run.removeStatusListener(_runTurned);
      _run = run..addStatusListener(_runTurned);
    }
    _syncControls(building: true);
  }

  @override
  void didUpdateWidget(PhotoViewerView old) {
    super.didUpdateWidget(old);
    _take();
  }

  @override
  void dispose() {
    _run.removeStatusListener(_runTurned);
    _back.dispose();
    _controls.dispose();
    super.dispose();
  }

  // ---- The photos ----

  /// Takes the photos it was given. The one it is on going missing means
  /// someone else removed it: it closes (V2PhotoGone).
  void _take() {
    if (_leaving != null) return;
    if (widget.photos.any((photo) => photo.id == _currentId)) {
      _photos = widget.photos;
      return;
    }
    if (!widget.listed || _acting == _currentId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _close(left: PhotoLeft.gone, how: PhotoLeaving.fading);
    });
  }

  int get _index {
    final at = _photos.indexWhere((photo) => photo.id == _currentId);
    return at < 0 ? 0 : at;
  }

  bool get _still => ReduceMotion.isOn(context);

  ToastController? get _toasts {
    final place = _toastPlace.currentContext;
    return place == null ? null : ToastHost.maybeOf(place);
  }

  // ---- What shows ----

  void _change(VoidCallback change) {
    setState(change);
    _syncControls();
  }

  void _runTurned(AnimationStatus status) {
    if (mounted) _change(() {});
  }

  void _backTurned(AnimationStatus status) {
    if (status.isCompleted && mounted) _change(() => _letGo = null);
  }

  /// The controls show once the photo is open and at rest, and stay away
  /// while it is pulled, zoomed, tapped bare or leaving. They fade
  /// (Motion 53, "Names and buttons fade in after").
  void _syncControls({bool building = false}) {
    final show =
        _run.status.isCompleted &&
        (_pull == null || _still) &&
        _letGo == null &&
        !_bare &&
        !_zoomed &&
        _leaving == null;
    if (show == _controlsShow) return;
    if (building) {
      _controlsShow = show;
    } else {
      setState(() => _controlsShow = show);
    }
    unawaited(show ? _controls.forward() : _controls.reverse());
  }

  void _seen({double? top, double? footer}) {
    _topSeen = top ?? _topSeen;
    _footerSeen = footer ?? _footerSeen;
    if (_measuring || (_topSeen == _top && _footerSeen == _footer)) return;
    _measuring = true;
    // After the frame: this is heard while it is laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measuring = false;
      if (!mounted) return;
      setState(() {
        _top = _topSeen;
        _footer = _footerSeen;
      });
    });
  }

  // ---- The pull (Motion 53) ----

  void _pullBegan(DragStartDetails details) {
    _back.stop();
    _speed = VelocityTracker.withKind(details.kind ?? PointerDeviceKind.touch);
    _pullFrom = details.globalPosition;
    _change(() {
      _letGo = null;
      _pull = Offset.zero;
    });
  }

  void _pulled(DragUpdateDetails details) {
    final stamp = details.sourceTimeStamp;
    if (stamp != null) _speed?.addPosition(stamp, details.globalPosition);
    setState(() => _pull = details.globalPosition - _pullFrom);
  }

  void _pullEnded() {
    final pull = _pull;
    if (pull == null) return;
    final speed = _speed?.getVelocity().pixelsPerSecond ?? Offset.zero;
    final height = MediaQuery.sizeOf(context).height;
    final from = (
      box: PhotoPull.box(_full, pull, height),
      dim: PhotoPull.dim(pull, height),
    );
    if (PhotoPull.closes(pull, speed)) {
      _close(
        how: _tile == null || _still
            ? PhotoLeaving.fading
            : PhotoLeaving.landing,
        landing: _still
            ? null
            : PhotoLanding(
                from: from.box,
                dimFrom: from.dim,
                velocity: speed,
                length: _leaveLength,
              ),
      );
    } else if (_still) {
      _change(() => _pull = null);
    } else {
      _change(() {
        _letGo = from;
        _pull = null;
      });
      unawaited(_back.forward(from: 0));
    }
  }

  Duration get _leaveLength => switch (ModalRoute.of(context)) {
    final TransitionRoute<dynamic> route => route.reverseTransitionDuration,
    _ => AppDurations.durationBase,
  };

  // ---- Leaving ----

  void _closeByHand() => _close(
    how: _tile == null || _still ? PhotoLeaving.fading : PhotoLeaving.landing,
  );

  void _close({
    PhotoLeft? left,
    required PhotoLeaving how,
    PhotoLanding? landing,
  }) {
    if (_leaving != null || !mounted) return;
    _change(() {
      _leaving = how;
      _landing = landing;
    });
    // A sheet of its own may be over it: that goes first.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      Navigator.of(context).popUntil((over) => over == route);
    }
    if (context.canPop()) {
      context.pop(left);
    } else {
      context.go(AppRoutes.home);
    }
  }

  // ---- Save, Share, the menu (Motion 55) ----

  String _when(EventPhoto photo) {
    final strings = AppLocalizations.of(context);
    final reading = ref.read(phoneTimeZoneProvider).wallClock(photo.addedAt);
    return strings.eventDayAndTime(
      reading,
      strings.eventClockTime(
        reading,
        twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
    );
  }

  String get _fileName {
    final strings = AppLocalizations.of(context);
    final event = _people.event?.title;
    return photoFileName(
      event == null
          ? strings.photoOpenShareNamePlain(AppConfig.appName)
          : strings.photoOpenShareName(event),
    );
  }

  Future<void> _save(EventPhoto photo) async {
    if (_working || _saved.contains(photo.id)) return;
    final strings = AppLocalizations.of(context);
    final PhotoSaved went;
    _working = true;
    try {
      went = await savePhoto(ref, photo, name: _fileName);
    } finally {
      _working = false;
    }
    if (!mounted) return;
    switch (went) {
      case PhotoSaved.saved:
        setState(() => _saved.add(photo.id));
        unawaited(HapticFeedback.lightImpact());
        _toasts?.show(
          AppToastMessage.confirm(
            strings.photoOpenSavedToast,
            entrance: AppToastEntrance.settle,
          ),
        );
      case PhotoSaved.notAllowed:
        await showPhotoSaveOff(
          context,
          onSettings: () =>
              unawaited(ref.read(photoSaverProvider).openSettings()),
        );
      case PhotoSaved.failed:
        _toasts?.show(
          AppToastMessage.problem(
            strings.photoOpenSaveFailed,
            onRetry: () {
              if (mounted) unawaited(_save(photo));
            },
          ),
        );
    }
  }

  Future<void> _share(EventPhoto photo) async {
    if (_working) return;
    final strings = AppLocalizations.of(context);
    final button = _shareKey.currentContext?.findRenderObject();
    final origin = button is RenderBox && button.hasSize
        ? button.localToGlobal(Offset.zero) & button.size
        : null;
    final bool went;
    _working = true;
    try {
      went = await sharePhoto(ref, photo, name: _fileName, origin: origin);
    } finally {
      _working = false;
    }
    if (went || !mounted) return;
    _toasts?.show(
      AppToastMessage.problem(
        strings.photoOpenShareFailed,
        onRetry: () {
          if (mounted) unawaited(_share(photo));
        },
      ),
    );
  }

  Future<void> _menu(EventPhoto photo) async {
    if (_working) return;
    final strings = AppLocalizations.of(context);
    final name = _people.nameOf(photo);
    final covers = ref.read(eventCoversProvider).value;
    final choice = await showPhotoMenu(
      context,
      title: _people.isMine(photo)
          ? strings.photoOpenMenuYours
          : name == null
          ? strings.photoOpenMenuSomeones
          : strings.photoOpenMenuTheirs(name),
      when: _when(photo),
      canRemove: _people.canRemove(photo),
      canReport: _people.canReport(photo),
      reportMessage: name == null
          ? strings.photoOpenReportMessageSomeone(AppConfig.appName)
          : strings.photoOpenReportMessage(AppConfig.appName, name),
      canSetCover: _people.canSetCover,
      isCover: covers == null
          ? photo.isCover
          : covers[widget.eventId] == photo.id,
    );
    if (choice == null || !mounted) return;
    await switch (choice) {
      PhotoMenuChoice.makeCover => _cover(photo, off: false),
      PhotoMenuChoice.stopCover => _cover(photo, off: true),
      PhotoMenuChoice.remove ||
      PhotoMenuChoice.report => _takeAway(photo, choice),
    };
  }

  /// Makes [photo] the event's cover. Done, it flies to the top of the
  /// event (Motion 59 · A photo becomes the cover), or from the album back
  /// into its tile, which says so. With [off] it stops being the cover, and
  /// goes back into its tile. With Reduce Motion on it fades instead.
  Future<void> _cover(EventPhoto photo, {required bool off}) async {
    if (_working || _leaving != null) return;
    final strings = AppLocalizations.of(context);
    final PhotoTaken went;
    _working = true;
    try {
      went = await setPhotoAsCover(ref, photo, off: off);
    } finally {
      _working = false;
    }
    if (!mounted) return;
    switch (went) {
      case PhotoTaken.done:
        final groupId = _people.event?.groupId;
        final stays =
            groupId != null &&
            ref.read(photosPassProvider(groupId)).value?.state ==
                PhotosPassState.on;
        _coverBox = off ? null : widget.coverPlace?.makeReady();
        final PhotoLeft? left;
        if (off) {
          left = stays ? PhotoLeft.coverOffStays : PhotoLeft.coverOff;
        } else {
          left = _coverBox == null ? PhotoLeft.madeCover : null;
        }
        _close(
          left: left,
          how: _still || (_coverBox ?? _tile) == null
              ? PhotoLeaving.fading
              : PhotoLeaving.landing,
        );
      case PhotoTaken.gone:
        _close(left: PhotoLeft.gone, how: PhotoLeaving.taken);
        refreshPhotos(ref, widget.eventId, groupId: _people.event?.groupId);
      case PhotoTaken.failed:
        _toasts?.show(
          AppToastMessage.problem(
            strings.eventCoverChangeFailed,
            onRetry: () {
              if (mounted) unawaited(_cover(photo, off: off));
            },
          ),
        );
    }
  }

  /// Removes or reports [photo]. Done, it shrinks and fades away and the
  /// screen under says so (V2PhotoRemoved, V2PhotoReported).
  Future<void> _takeAway(EventPhoto photo, PhotoMenuChoice choice) async {
    if (_working || _leaving != null) return;
    final strings = AppLocalizations.of(context);
    final removes = choice == PhotoMenuChoice.remove;
    final PhotoTaken went;
    _working = true;
    _acting = photo.id;
    try {
      went = await (removes
          ? removePhoto(ref, photo)
          : reportPhoto(ref, photo));
    } finally {
      _working = false;
      _acting = null;
    }
    if (!mounted) return;
    switch (went) {
      case PhotoTaken.done:
      case PhotoTaken.gone:
        _close(
          left: went == PhotoTaken.gone
              ? PhotoLeft.gone
              : removes
              ? PhotoLeft.removed
              : PhotoLeft.reported,
          how: PhotoLeaving.taken,
        );
        refreshPhotos(ref, widget.eventId, groupId: _people.event?.groupId);
      case PhotoTaken.failed:
        _toasts?.show(
          AppToastMessage.problem(
            removes
                ? strings.photoOpenRemoveFailed
                : strings.photoOpenReportFailed,
            onRetry: () {
              if (mounted) unawaited(_takeAway(photo, choice));
            },
          ),
        );
        // It may have gone meanwhile by someone else's hand.
        _take();
    }
  }

  // ---- The screen ----

  String _label(EventPhoto photo, int position) {
    final strings = AppLocalizations.of(context);
    final when = _when(photo);
    if (_people.isMine(photo)) {
      return strings.photoOpenLabelYours(position, _photos.length, when);
    }
    return strings.photoOpenLabel(
      position,
      _photos.length,
      _people.nameOf(photo) ?? strings.photoOpenSomeone,
      when,
    );
  }

  @override
  Widget build(BuildContext context) {
    _people = PhotoPeople.watch(ref, widget.eventId);
    ref.watch(phoneTimeZoneProvider);
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    if (_photos.isEmpty) {
      return FadeTransition(
        opacity: _run,
        child: ColoredBox(color: c.bg),
      );
    }
    final screen = MediaQuery.sizeOf(context);
    final index = _index;
    final photo = _photos[index];
    final top = _top == 0
        ? MediaQuery.paddingOf(context).top + AppSizes.topBar
        : _top;
    final room = EdgeInsets.only(top: top, bottom: _footer);
    final full = _full = PhotoRest.box(
      room.deflateRect(Offset.zero & screen),
      photo.width / photo.height,
    );
    final open = _run.status.isCompleted && _leaving == null;
    final pulls = open && !_zoomed;

    final pages = PhotoPager(
      photos: _photos,
      index: index,
      onIndex: (to) => _change(() => _currentId = _photos[to].id),
      room: room,
      labelOf: (shown) => _label(shown, _photos.indexOf(shown) + 1),
      onTap: () => _change(() => _bare = !_bare),
      onZoomed: (zoomed) => _change(() => _zoomed = zoomed),
    );
    final controls = FadeTransition(
      opacity: _controls.drive(CurveTween(curve: AppEasing.easeSettle)),
      child: IgnorePointer(
        ignoring: !_controlsShow,
        child: Column(
          children: [
            MeasuredHeight(
              onHeight: (height) => _seen(top: height),
              child: PhotoOpenTopBar(
                count: widget.listed
                    ? strings.photoOpenCount(index + 1, _photos.length)
                    : null,
                onClose: _closeByHand,
                onMore: () => unawaited(_menu(photo)),
              ),
            ),
            const Spacer(),
            MeasuredHeight(
              onHeight: (height) => _seen(footer: height),
              child: PhotoOpenFooter(
                personId: photo.userId,
                name: _people.isMine(photo)
                    ? strings.photoOpenYou
                    : _people.nameOf(photo) ?? strings.photoOpenSomeone,
                when: _when(photo),
                saved: _saved.contains(photo.id),
                onSave: () => unawaited(_save(photo)),
                onShare: () => unawaited(_share(photo)),
                shareKey: _shareKey,
              ),
            ),
          ],
        ),
      ),
    );
    // Toasts sit in the room between the bars, just over who added the
    // photo (V2PhotoSaved).
    final toasts = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: ToastHost(child: SizedBox.expand(key: _toastPlace)),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_run, _back]),
      builder: (context, _) {
        // The tile it would land on: the last one seen while it leaves,
        // should the tile go mid-way.
        final tile = _tile =
            _coverBox ??
            widget.places?.of(_currentId) ??
            (_leaving == null ? null : _tile);
        final stage = PhotoStage.at(
          status: _run.status,
          run: _run.value,
          still: _still,
          full: full,
          tile: tile,
          screenHeight: screen.height,
          pull: _pull,
          letGo: _letGo,
          settled: _back.value,
          leaving: _leaving,
          landing: _landing,
        );
        final flight = stage.flight;
        return Opacity(
          opacity: stage.all.clamp(0, 1),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (tile != null && stage.hidesTile)
                Positioned.fromRect(
                  key: const ValueKey(_Layer.tile),
                  rect: tile,
                  child: ColoredBox(color: widget.tileGround),
                ),
              IgnorePointer(
                key: const ValueKey(_Layer.ground),
                child: ColoredBox(color: c.bg.withValues(alpha: stage.ground)),
              ),
              GestureDetector(
                key: const ValueKey(_Layer.pages),
                onVerticalDragStart: pulls ? _pullBegan : null,
                onVerticalDragUpdate: pulls ? _pulled : null,
                onVerticalDragEnd: pulls ? (_) => _pullEnded() : null,
                onVerticalDragCancel: pulls ? _pullEnded : null,
                child: Opacity(
                  opacity: stage.pages,
                  child: Transform.scale(
                    scale: stage.pagesScale,
                    // About the photo's own middle, which the bars leave
                    // off the screen's.
                    origin: full.center - screen.center(Offset.zero),
                    child: pages,
                  ),
                ),
              ),
              if (flight != null)
                Positioned.fromRect(
                  key: const ValueKey(_Layer.flight),
                  rect: flight,
                  child: IgnorePointer(child: PhotoPicture(photo: photo)),
                ),
              KeyedSubtree(
                key: const ValueKey(_Layer.controls),
                child: controls,
              ),
              Positioned(
                key: const ValueKey(_Layer.toasts),
                left: 0,
                right: 0,
                top: top,
                // Never more than the room there is, at the largest text.
                bottom: math.min(_footer, math.max(0, screen.height - top)),
                child: toasts,
              ),
            ],
          ),
        );
      },
    );
  }
}
