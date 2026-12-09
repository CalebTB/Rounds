import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import '../toast/toast_host.dart';
import 'measured_height.dart';

/// A setup step's body (MvpProfile, MvpGroup): [content] scrolls, with the
/// boards' `space-6` side margins and at most `content-max` wide, and
/// [action], the step's main button, is pinned under it, just above the
/// bottom safe area and never less than `space-4` from the screen's edge
/// or the keyboard, as the boards draw it: the content, a flexible space,
/// then the button.
///
/// Toasts shown from inside [content] (`ToastHost.of` from there, or a key
/// on it) rise `space-2` above the button's bar, which keeps `space-4`
/// above the button: `space-6` above the button, never over it.
///
/// When the button would take more than `pinnedActionMaxShare` of the room
/// (a long label at the largest text on a small phone, or with the
/// keyboard up), it gives way: it goes after the content, at the bottom
/// while there is room, and scrolls with it, so the fields keep theirs.
/// When it gives way while you are typing in it, it scrolls into view.
///
/// A form outside the setup steps passes its own board's [margin] and
/// [actionGap]: MvpCreate's are `space-4` and `space-3`. The bring list
/// pins its Add tile with it, with no [contentTop].
class PinnedActionBody extends StatefulWidget {
  const PinnedActionBody({
    super.key,
    required this.content,
    required this.action,
    this.margin = AppSpacing.space6,
    this.actionGap = AppSpacing.space4,
    this.contentTop = AppSpacing.space3,
  });

  /// What scrolls: a column that doesn't scroll by itself.
  final Widget content;

  /// The main button, a large `AppButton`, with any line under it that
  /// says why it can't be pressed yet (MvpCreateEmpty).
  final Widget action;

  /// The side margin of the content and the button.
  final double margin;

  /// Between the content and the button's bar.
  final double actionGap;

  /// Above the content, under the top bar. A screen whose content starts
  /// with its own large title passes 0, so the title sits where its other
  /// pushed screens put it.
  final double contentTop;

  @override
  State<PinnedActionBody> createState() => _PinnedActionBodyState();
}

enum _Part { scroll, bar }

class _PinnedActionBodyState extends State<PinnedActionBody> {
  /// Keeps the button's state as it moves between its two places.
  final _bar = GlobalKey();

  /// Whether the button scrolls with the content instead of being pinned.
  bool _flows = false;
  double? _barHeight;
  double? _room;
  bool _checking = false;

  /// Once this frame is done, puts the button where its height and the
  /// room let it be.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      final bar = _barHeight;
      final room = _room;
      if (!mounted || bar == null || room == null) return;
      final flows = bar > room * ComponentAmounts.pinnedActionMaxShare;
      if (flows == _flows) return;
      setState(() => _flows = flows);
      if (flows && _focusInBar) _showBarAfterFrame();
    });
  }

  /// Whether what has the keyboard's focus is inside the bar, such as the
  /// bring list's Add field.
  bool get _focusInBar {
    final bar = _bar.currentContext;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (bar == null || focused == null) return false;
    var inside = identical(focused, bar);
    focused.visitAncestorElements((above) {
      if (identical(above, bar)) inside = true;
      return !inside;
    });
    return inside;
  }

  /// A bar that gave way while you were typing in it goes after the
  /// content, past the bottom: this brings it back into view.
  void _showBarAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bar = _bar.currentContext;
      if (!mounted || bar == null) return;
      Scrollable.ensureVisible(
        bar,
        alignment: 1,
        duration: ReduceMotion.isOn(context)
            ? Duration.zero
            : AppDurations.durationBase,
        curve: AppEasing.easeGlide,
      );
    });
  }

  void _measured(double height) {
    if (height == _barHeight) return;
    _barHeight = height;
    _check();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxHeight != _room) {
          _room = box.maxHeight;
          _check();
        }
        final bar = MeasuredHeight(
          key: _bar,
          onHeight: _measured,
          child: _ActionBar(
            margin: widget.margin,
            gap: widget.actionGap,
            child: widget.action,
          ),
        );
        final scroll = MediaQuery.removePadding(
          context: context,
          // The top bar above takes the status bar's inset; pinned, the
          // button takes the bottom safe area.
          removeTop: true,
          removeBottom: !_flows,
          child: ToastHost(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    widget.margin,
                    widget.contentTop,
                    widget.margin,
                    AppSpacing.space6,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _Width(child: widget.content),
                  ),
                ),
                if (_flows)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Align(alignment: Alignment.bottomCenter, child: bar),
                  ),
              ],
            ),
          ),
        );
        return CustomMultiChildLayout(
          delegate: _PinnedBar(),
          children: [
            LayoutId(id: _Part.scroll, child: scroll),
            if (!_flows) LayoutId(id: _Part.bar, child: bar),
          ],
        );
      },
    );
  }
}

/// The scroll area above, the pinned button under it at its own height.
///
/// A button that has grown past its share keeps no more than that for the
/// one frame before it moves into the scroll, so the content never loses
/// its room, even then.
class _PinnedBar extends MultiChildLayoutDelegate {
  _PinnedBar();

  @override
  void performLayout(Size size) {
    var barHeight = 0.0;
    if (hasChild(_Part.bar)) {
      barHeight = layoutChild(
        _Part.bar,
        BoxConstraints(
          minWidth: size.width,
          maxWidth: size.width,
          maxHeight: size.height * ComponentAmounts.pinnedActionMaxShare,
        ),
      ).height;
      positionChild(_Part.bar, Offset(0, size.height - barHeight));
    }
    layoutChild(
      _Part.scroll,
      BoxConstraints.tight(Size(size.width, size.height - barHeight)),
    );
    positionChild(_Part.scroll, Offset.zero);
  }

  @override
  bool shouldRelayout(_PinnedBar oldDelegate) => false;
}

/// The button's place: [margin] from the sides and [gap] under the
/// content, then the bottom safe area, never less than `space-4` from the
/// screen's edge or the keyboard.
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.margin,
    required this.gap,
    required this.child,
  });

  final double margin;
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
      child: Padding(
        padding: EdgeInsets.fromLTRB(margin, gap, margin, 0),
        child: _Width(child: child),
      ),
    );
  }
}

/// At most `content-max` wide, in the middle.
class _Width extends StatelessWidget {
  const _Width({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
        child: child,
      ),
    );
  }
}
