import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/photo_album.dart';
import '../shared/photo_places.dart';
import 'album_event_section.dart';
import 'album_year_chips.dart';
import 'album_year_glide.dart';
import 'album_years.dart';

/// The album once it has photos (V2Album, V2AlbumYear, V2AlbumLapsed):
/// [title] and the jump by year stay put, and under them the list scrolls,
/// each of [years] under its heading, newest first, each event with its
/// newest photos (`AlbumEventSection`). [lineOf] words the line under an
/// event's name; [onOpenEvent] opens it on its Photos page.
///
/// A year's pill glides the list to that year (`AlbumYearGlide`, Motion
/// 56), and the fill follows the list: scroll into 2026 by hand and 2026
/// fills. A year is reached once its heading is at the top of the list,
/// and the last one when the list is at its end. With one year there is
/// nothing to jump to, and no pills.
///
/// When [title] and the pills would take more than half the screen, as at
/// the largest text on a small phone, the title scrolls away with the
/// list and only the pills stay, so the photos keep their room. No board
/// draws that.
///
/// It is the scrolling body a pull down wants. The photos' tiles tell the
/// `PhotoPlacesScope` here where they are, for the open photo (Motion 53).
class AlbumBody extends StatefulWidget {
  const AlbumBody({
    super.key,
    required this.title,
    required this.years,
    required this.lineOf,
    required this.onOpenEvent,
  });

  /// `AlbumTitle`.
  final Widget title;

  /// Never empty.
  final List<AlbumYear> years;
  final String Function(AlbumEvent event) lineOf;
  final ValueChanged<AlbumEvent> onOpenEvent;

  @override
  State<AlbumBody> createState() => _AlbumBodyState();
}

class _AlbumBodyState extends State<AlbumBody>
    with SingleTickerProviderStateMixin {
  /// The most of the screen's height the title and the pills take while
  /// they stay put.
  static const _pinnedShare = 0.5;

  /// How near the top of the list a heading counts as there, in points.
  static const _reached = 1.0;

  final _scroll = ScrollController();
  late final _glide = AlbumYearGlide(vsync: this, scroll: _scroll);
  final _headings = <int, GlobalKey>{};

  /// The year whose pill is filled.
  late int _year = widget.years.first.year;

  /// Whether the title stays put over the list, as the boards draw it.
  bool _titleStays = true;
  bool _checking = false;
  double _top = 0;
  double _room = 0;

  /// What the last check of [_titleStays] was made for.
  (Size, TextScaler)? _checkedFor;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A new screen size or text size: try the boards' layout again.
    final now = (MediaQuery.sizeOf(context), MediaQuery.textScalerOf(context));
    if (_checkedFor != now) {
      _checkedFor = now;
      _titleStays = true;
    }
  }

  @override
  void didUpdateWidget(AlbumBody old) {
    super.didUpdateWidget(old);
    final years = {for (final year in widget.years) year.year};
    _headings.removeWhere((year, _) => !years.contains(year));
    if (!years.contains(_year)) _year = widget.years.first.year;
  }

  @override
  void dispose() {
    _glide.dispose();
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _headingOf(int year) => _headings.putIfAbsent(year, GlobalKey.new);

  /// Where [year]'s heading sits in the list, as a scroll offset, or null
  /// before the list has laid out. The first year's is the list's start,
  /// so its pill shows the title again when that scrolls.
  double? _topOf(int year) {
    if (year == widget.years.first.year) return 0;
    final heading = _headings[year]?.currentContext?.findRenderObject();
    if (heading == null || !heading.attached) return null;
    return RenderAbstractViewport.of(
      heading,
    ).getOffsetToReveal(heading, 0).offset;
  }

  /// The year the list is at: the last whose heading has reached the top,
  /// or the last of all once the list is at its end.
  int _yearAt(ScrollMetrics list) {
    final years = widget.years;
    if (list.maxScrollExtent > 0 &&
        list.pixels >= list.maxScrollExtent - _reached) {
      return years.last.year;
    }
    var at = years.first.year;
    for (final year in years.skip(1)) {
      final top = _topOf(year.year);
      if (top == null || top > list.pixels + _reached) break;
      at = year.year;
    }
    return at;
  }

  bool _scrolled(ScrollUpdateNotification scrolled) {
    // The pills' own sideways scroll, and the glide to a picked year,
    // leave the fill alone.
    if (scrolled.metrics.axis != Axis.vertical || _glide.running) return false;
    final at = _yearAt(scrolled.metrics);
    if (at != _year) setState(() => _year = at);
    return false;
  }

  void _pick(int year) {
    setState(() => _year = year);
    if (!_scroll.hasClients) return;
    final list = _scroll.position;
    unawaited(
      _glide.to(
        () => (_topOf(year) ?? list.pixels).clamp(
          list.minScrollExtent,
          list.maxScrollExtent,
        ),
        plan: ReduceMotion.plan(
          context,
          duration: AppDurations.durationBase,
          curve: AppEasing.easeGlide,
        ),
      ),
    );
  }

  /// Runs during layout: keeps the height, and changes what is built only
  /// after the frame.
  void _measured(double top) {
    _top = top;
    if (!_titleStays || _checking || top <= _room * _pinnedShare) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (mounted && _titleStays && _top > _room * _pinnedShare) {
        setState(() => _titleStays = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final years = widget.years;
    final title = ContentMargins(child: widget.title);
    final pills = years.length < 2
        ? null
        : AlbumYearChips(
            years: [for (final year in years) year.year],
            picked: _year,
            onPicked: _pick,
          );
    final list = PhotoPlacesScope(
      child: Listener(
        // A finger on the list takes it over from a glide.
        onPointerDown: (_) => _glide.stop(),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: _scrolled,
          child: AnimatedBuilder(
            animation: _glide.changes,
            builder: (context, list) =>
                Opacity(opacity: _glide.shown, child: list),
            child: CustomScrollView(
              controller: _scroll,
              slivers: [
                if (!_titleStays) SliverToBoxAdapter(child: title),
                for (final year in years) ...[
                  SliverToBoxAdapter(
                    child: ContentMargins(
                      child: AlbumYearHeading(
                        year.year,
                        key: _headingOf(year.year),
                      ),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: year.events.length,
                    findChildIndexCallback: (key) {
                      final at = year.events.indexWhere(
                        (event) => ValueKey(event.eventId) == key,
                      );
                      return at < 0 ? null : at;
                    },
                    itemBuilder: (context, at) {
                      final event = year.events[at];
                      return ContentMargins(
                        key: ValueKey(event.eventId),
                        child: AlbumEventSection(
                          event: event,
                          line: widget.lineOf(event),
                          onOpen: () => widget.onOpenEvent(event),
                        ),
                      );
                    },
                  ),
                ],
                const SliverPadding(
                  padding: EdgeInsets.only(bottom: AppSpacing.space6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, room) {
        _room = room.maxHeight;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Never more than its share of the screen: for the one frame
            // that finds it taller, what doesn't fit is cut.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: room.maxHeight * _pinnedShare,
              ),
              child: MeasuredHeight(
                onHeight: _measured,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [if (_titleStays) title, ?pills],
                ),
              ),
            ),
            Expanded(child: list),
          ],
        );
      },
    );
  }
}
