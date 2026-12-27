import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/event_cover_amounts.dart';
import '../../../core/theme/event_pages_amounts.dart';
import 'event_pages_controller.dart';
import 'event_pages_layout.dart';

/// An event's two pages, Details and Photos, side by side under one
/// heading and the switch (V2EventDetails, V2PhotosAll; Motion 60 ·
/// Details and Photos).
///
/// "Both pages follow your finger. The thumb moves with them, live." A
/// sideways drag anywhere turns the pages, and letting go finishes on
/// Settle; a swipe in from the left edge is still the phone's own Back,
/// which is asked first (`EdgeSwipeBack`). Each page scrolls by itself and
/// keeps its place.
///
/// "Scrolled, the top folds away live": the [heading] moves up with the
/// page showing and fades, and the [pageSwitch] stops under the bar, on
/// `bg`, with the page running under it (V2PhotosScrolled).
///
/// The heading is part of each page's scroll, at its top, so it is read
/// and reached as the rest of the page is, at any text size
/// (`EventPagesTop`, which each page starts its scroll with). While the
/// pages turn it is drawn once over them instead, in the same place, so
/// it stays still as they slide. The switch is always over the pages.
///
/// With a [cover] (photos-2; V2EventCoverUpcoming) its picture runs across
/// the top, up under the bar and the phone's status bar, over the heading.
/// It is drawn once, over the pages, and stays still as they turn. It
/// folds away first as a page scrolls, and pulled down it stretches. An
/// event with a cover and no Photos page has [details] alone, with no
/// [pageSwitch] (V2FreeEventCover).
///
/// With Reduce Motion on nothing slides: one page fades into the other,
/// fast.
class EventPages extends StatelessWidget {
  const EventPages({
    super.key,
    required this.controller,
    required this.heading,
    this.pageSwitch,
    required this.details,
    this.photos,
    this.cover,
  }) : assert((pageSwitch == null) == (photos == null));

  final EventPagesController controller;

  /// What stands above the switch: the event's name, and what a past
  /// event or a poll has with it.
  final Widget heading;
  final Widget? pageSwitch;

  /// Each page, given what to start its scroll with.
  final Widget Function(BuildContext context, EventPagesTop top) details;
  final Widget Function(BuildContext context, EventPagesTop top)? photos;

  /// The event's cover, filling the room it is given; the controller says
  /// whether there is one now (`EventPagesController.covered`).
  final Widget? cover;

  /// How tall the cover is with all its room, and how much further down
  /// the heading starts under one.
  static double coverHeightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + EventCoverAmounts.eventUnderStatus;
  static const double coverGap = AppSpacing.space4 - AppSpacing.space2;

  /// One copy of the heading, in the side margins, fading as it folds. It
  /// shows while the pages turn ([whileTurning]) or while they rest, on
  /// [ground] when it has to cover what is under it.
  Widget _heading({required bool whileTurning, Color? ground}) =>
      AnimatedBuilder(
        animation: controller,
        child: ContentMargins(child: heading),
        builder: (context, child) {
          final room =
              (controller.coverHeight(coverHeightOf(context)) + coverGap) *
              controller.coverOpen;
          controller.coverRoomIs(room);
          final fading = Padding(
            padding: EdgeInsets.only(top: room),
            child: Opacity(
              opacity: math.max(
                0,
                1 - EventPagesAmounts.headingFade * controller.headingShare,
              ),
              child: child,
            ),
          );
          return EventPagesSlot(
            shown: controller.turning == whileTurning,
            child: ground == null
                ? fading
                : ColoredBox(color: ground, child: fading),
          );
        },
      );

  /// The heading and the switch as the screen lays them out, over the
  /// pages: the heading tells the controller how tall it is, and is drawn
  /// here only while the pages turn.
  Widget _top(BuildContext context) {
    final c = context.colors;
    final pageSwitch = this.pageSwitch;
    final cover = this.cover;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -controller.fold),
        child: child,
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // It takes no touches, so the page under it can still be
              // scrolled and pulled down from there.
              IgnorePointer(
                child: MeasuredHeight(
                  onHeight: controller.headingIs,
                  child: _heading(whileTurning: true, ground: c.bg),
                ),
              ),
              // Its ground reaches up over the gap it keeps under the bar,
              // so the page doesn't show between the two once the heading
              // has folded away (V2PhotosScrolled).
              if (pageSwitch != null)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -EventPagesAmounts.pinnedGap,
                      height: EventPagesAmounts.pinnedGap,
                      child: IgnorePointer(child: ColoredBox(color: c.bg)),
                    ),
                    ColoredBox(
                      color: c.bg,
                      child: ContentMargins(
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.space3,
                          ),
                          child: pageSwitch,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (cover != null)
            Positioned.fill(
              child: _CoverRoom(controller: controller, child: cover),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final top = EventPagesTop(
      heights: controller.topRoom,
      hasSwitch: pageSwitch != null,
      stays: EventPagesStays(room: controller.topRoom),
      room: EventPagesTopSpace(
        room: controller.topRoom,
        child: _heading(whileTurning: false),
      ),
    );
    double width() => context.size!.width;
    final photos = this.photos;
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      gestures: {
        if (photos != null)
          HorizontalDragGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<
                HorizontalDragGestureRecognizer
              >(() => HorizontalDragGestureRecognizer(debugOwner: this), (
                drag,
              ) {
                drag
                  ..onStart = ((_) => controller.dragStart())
                  ..onUpdate = ((details) => controller.dragBy(
                    -details.primaryDelta! / width(),
                    still: still,
                  ))
                  ..onEnd = ((details) => controller.dragEnd(
                    -details.velocity.pixelsPerSecond.dx / width(),
                    still: still,
                  ))
                  ..onCancel = (() => controller.dragEnd(0, still: still));
              }),
      },
      child: ClipRect(
        child: EventPagesLayout(
          room: controller.topRoom,
          onPageHeight: controller.pageHeightIs,
          children: [
            _Page(
              controller: controller,
              page: EventPagesController.details,
              still: still,
              child: details(context, top),
            ),
            if (photos != null)
              _Page(
                controller: controller,
                page: EventPagesController.photos,
                still: still,
                child: photos(context, top),
              ),
            _top(context),
          ],
        ),
      ),
    );
  }
}

/// Where the cover's picture is, at the top of the pages: as tall as its
/// room is open, and taller by as much as a page is pulled down past its
/// top, so no gap shows over it.
class _CoverRoom extends StatelessWidget {
  const _CoverRoom({required this.controller, required this.child});

  final EventPagesController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: child,
    builder: (context, child) {
      final open = controller.coverOpen;
      if (open <= 0) return const SizedBox.shrink();
      final pulled = math.max(0.0, -controller.fold);
      final height = controller.coverHeight(EventPages.coverHeightOf(context));
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: -pulled,
            height: height * open + pulled,
            child: Opacity(opacity: controller.coverShown, child: child),
          ),
        ],
      );
    },
  );
}

/// One of the two pages: where the turn has it, telling the controller how
/// far it has scrolled. The page not showing is kept, and neither drawn
/// nor touched.
class _Page extends StatelessWidget {
  const _Page({
    required this.controller,
    required this.page,
    required this.still,
    required this.child,
  });

  final EventPagesController controller;
  final int page;
  final bool still;
  final Widget child;

  bool _scrolled(ScrollMetrics metrics, int depth) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      controller.scrolledTo(page, metrics.pixels);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final first = page == EventPagesController.details;
    return AnimatedBuilder(
      animation: controller,
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (told) => _scrolled(told.metrics, told.depth),
        child: NotificationListener<ScrollNotification>(
          onNotification: (told) => _scrolled(told.metrics, told.depth),
          child: child,
        ),
      ),
      builder: (context, child) {
        final at = controller.at;
        final away = first ? at >= 1 : at <= 0;
        final shown = first ? 1 - controller.share : controller.share;
        return Offstage(
          offstage: away,
          child: FractionalTranslation(
            translation: Offset(still ? 0 : page - at, 0),
            child: Transform.translate(
              offset: Offset(0, controller.shiftOf(page)),
              // With Reduce Motion on, the two fade across each other.
              child: IgnorePointer(
                ignoring: still && shown < GestureAmounts.backPastShare,
                child: Opacity(opacity: still ? shown : 1, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}
