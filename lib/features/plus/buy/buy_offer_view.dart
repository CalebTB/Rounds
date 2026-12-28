import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../pass/group_pass.dart';
import 'buy_button.dart';
import 'buy_comes_into_view.dart';
import 'buy_gets.dart';
import 'buy_header.dart';
import 'buy_notes.dart';
import 'buy_photo_fan.dart';
import 'buy_plans.dart';
import 'buy_pull.dart';
import 'buy_sheet.dart';
import 'buy_small_print.dart';
import 'buy_state.dart';

/// What the Buy screen's buttons do.
typedef BuyActions = ({
  VoidCallback close,
  VoidCallback restore,
  ValueChanged<PassPlan> pick,
  VoidCallback buy,
  VoidCallback tryAgain,
});

/// How the offer is laid out on this phone, at this text size.
enum _Fit {
  /// All of it at once, the list spread over the room left (V2PlusBuy).
  whole,

  /// Too tall for that: it scrolls under a bar with the button
  /// (V2PlusBuyLarge).
  pinned,

  /// The button alone would take most of the screen: it scrolls too.
  flowing,
}

/// The Buy screen until Rounds+ is on: the plum head, the photos, what
/// Rounds+ brings, the plans or the note in their place, the button and the
/// small print.
///
/// It is drawn whole where it fits, as on most phones. A phone too short
/// for it, or larger text, gets it scrolling with the button pinned in a
/// bar, and on the shortest phones or with larger text no photos, so the
/// plans aren't far down.
class BuyOfferView extends StatefulWidget {
  const BuyOfferView({
    super.key,
    required this.state,
    required this.line,
    required this.groupName,
    required this.pull,
    required this.actions,
    this.sheetKey,
    this.bare = false,
  });

  final BuyState state;

  /// Under the title: who pays, or when it ended.
  final String? line;
  final String? groupName;
  final BuyPull pull;
  final BuyActions actions;

  /// On the sheet, for where the thank-you's plum grows from.
  final Key? sheetKey;

  /// Without its grounds, while it fades out over the thank-you's.
  final bool bare;

  @override
  State<BuyOfferView> createState() => _BuyOfferViewState();
}

class _BuyOfferViewState extends State<BuyOfferView> {
  _Fit _fit = _Fit.whole;

  /// The room and text size [_fit] was found for.
  Object? _fitFor;

  /// The line, kept while it folds away.
  BuyLine? _said;

  @override
  void initState() {
    super.initState();
    _said = widget.state.line;
  }

  @override
  void didUpdateWidget(BuyOfferView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final line = widget.state.line;
    if (line != null) _said = line;
  }

  void _change(_Fit fit) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && fit != _fit) setState(() => _fit = fit);
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final text = MediaQuery.textScalerOf(context);
      final now = (room.biggest, text);
      if (now != _fitFor) {
        _fitFor = now;
        _fit = _Fit.whole;
      }
      final share = text.scale(1);
      return switch (_fit) {
        _Fit.whole => _whole(room.maxHeight),
        _Fit.pinned => _pinned(
          room.maxHeight,
          photos:
              share <= PlusBuyAmounts.fanMostText &&
              room.maxHeight >= PlusBuyAmounts.fanLeastRoom,
        ),
        _Fit.flowing => _flowing(room.maxHeight),
      };
    },
  );

  Widget _header({required bool overPhotos}) => BuyHeader(
    line: widget.line,
    under: overPhotos ? PlusBuyAmounts.headUnder : AppSpacing.space4,
    sides: overPhotos ? BuyBar.words : BuyBar.wordsLarge,
    onClose: widget.actions.close,
    onRestore: widget.state.restoring ? null : widget.actions.restore,
    restores: switch (widget.state.phase) {
      BuyPhase.taken || BuyPhase.onlyIphone => false,
      _ => true,
    },
  );

  /// Everything in the board's order, the list as tall as the room lets it.
  Widget _whole(double room) => BuyScroll(
    pull: widget.pull,
    child: MeasuredHeight(
      onHeight: (height) {
        // A line that opens over the plans may take it past the room. It
        // scrolls by that much then, rather than change its layout under
        // the finger.
        if (height > room && widget.state.line == null) _change(_Fit.pinned);
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: room),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BuyGround(bare: widget.bare, child: _header(overPhotos: true)),
              Expanded(
                child: BuySheet(
                  key: widget.sheetKey,
                  bare: widget.bare,
                  child: Padding(
                    padding: _under(
                      context,
                      least: AppSpacing.space2,
                      sides: AppSpacing.space4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _PhotosOverEdge(),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.space1,
                              vertical: AppSpacing.space3,
                            ),
                            child: BuyGets(),
                          ),
                        ),
                        ..._choice(),
                        const SizedBox(height: AppSpacing.space3),
                        _button(),
                        _print(over: AppSpacing.space3),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _pinned(double room, {required bool photos}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: BuyScroll(
          pull: widget.pull,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BuyGround(
                bare: widget.bare,
                child: _header(overPhotos: photos),
              ),
              BuySheet(
                key: widget.sheetKey,
                bare: widget.bare,
                rounded: photos,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space4,
                    0,
                    AppSpacing.space4,
                    AppSpacing.space4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (photos) const _PhotosOverEdge(),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: AppSpacing.space4,
                        ),
                        child: BuyGets(gap: AppSpacing.space4),
                      ),
                      ..._choice(),
                      _print(over: AppSpacing.space4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border(top: BorderSide(color: context.colors.fill)),
        ),
        child: MeasuredHeight(
          onHeight: (height) {
            if (height > room * ComponentAmounts.pinnedActionMaxShare) {
              _change(_Fit.flowing);
            }
          },
          child: Padding(
            padding: _under(
              context,
              least: AppSpacing.space3,
              sides: AppSpacing.space4,
              top: AppSpacing.space3,
            ),
            child: _button(),
          ),
        ),
      ),
    ],
  );

  Widget _flowing(double room) => BuyScroll(
    pull: widget.pull,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: room),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BuyGround(bare: widget.bare, child: _header(overPhotos: false)),
          BuySheet(
            key: widget.sheetKey,
            bare: widget.bare,
            rounded: false,
            child: Padding(
              padding: _under(
                context,
                least: AppSpacing.space4,
                sides: AppSpacing.space4,
                top: AppSpacing.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BuyGets(gap: AppSpacing.space4),
                  const SizedBox(height: AppSpacing.space4),
                  ..._choice(),
                  const SizedBox(height: AppSpacing.space3),
                  _button(),
                  _print(over: AppSpacing.space3),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// The bottom safe area and [least] under it.
  static EdgeInsets _under(
    BuildContext context, {
    required double least,
    required double sides,
    double top = 0,
  }) => EdgeInsets.fromLTRB(
    sides,
    top,
    sides,
    MediaQuery.viewPaddingOf(context).bottom + least,
  );

  Widget _button() => BuyButton(
    state: widget.state,
    onBuy: widget.actions.buy,
    onTryAgain: widget.actions.tryAgain,
    onClose: widget.actions.close,
  );

  /// The line, then the plans or the note in their place.
  List<Widget> _choice() {
    final state = widget.state;
    final said = _said;
    final note = BuyNote.shows(state.phase);
    final plans = switch (state.prices) {
      BuyPrices.asking || BuyPrices.here => true,
      BuyPrices.unreachable || BuyPrices.refused => false,
    };
    final below = note || plans;
    return [
      Unfold(
        open: state.line != null,
        child: said == null
            ? const SizedBox.shrink()
            : BuyComesIntoView(
                key: ValueKey(said),
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: below ? AppSpacing.space3 : 0,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: BuyStatusLine(line: said),
                  ),
                ),
              ),
      ),
      if (below)
        KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: AppEasing.easeSettle,
          switchOutCurve: AppEasing.easeSettle,
          layoutBuilder: _fromTop,
          child: note
              ? BuyComesIntoView(
                  comes: switch (state.phase) {
                    BuyPhase.slow || BuyPhase.waiting => true,
                    _ => false,
                  },
                  child: BuyNote(state: state, groupName: widget.groupName),
                )
              : BuyPlans(state: state, onPick: widget.actions.pick),
        ),
    ];
  }

  Widget _print({required double over}) {
    final state = widget.state;
    return KeptSwitcher(
      duration: AppDurations.durationFast,
      switchInCurve: AppEasing.easeSettle,
      switchOutCurve: AppEasing.easeSettle,
      layoutBuilder: _fromTop,
      child: BuySmallPrint.shows(state)
          ? Padding(
              key: ValueKey((state.plan, state.phase == BuyPhase.slow)),
              padding: EdgeInsets.only(top: over),
              child: BuySmallPrint(state: state),
            )
          : null,
    );
  }

  /// The one coming in sets the size and is on top; those going out fade
  /// where they are.
  static Widget _fromTop(Widget? coming, List<Widget> going) => Stack(
    alignment: Alignment.topCenter,
    children: [
      for (final one in going)
        Positioned(left: 0, right: 0, top: 0, child: one),
      coming ?? const SizedBox.shrink(),
    ],
  );
}

/// The photos, [PlusBuyAmounts.fanOver] of them over the edge of the sheet.
class _PhotosOverEdge extends StatelessWidget {
  const _PhotosOverEdge();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: PlusBuyAmounts.fanMiddle - PlusBuyAmounts.fanOver,
    child: OverflowBox(
      alignment: Alignment.bottomCenter,
      maxHeight: PlusBuyAmounts.fanMiddle,
      child: BuyPhotoFan(),
    ),
  );
}
