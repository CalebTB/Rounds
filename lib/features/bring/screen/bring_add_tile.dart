import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/bring_failure.dart';
import 'bring_field_tile.dart';

/// Under the bring list's rows: the Add tile, which a tap turns into the
/// Add field in its place, with the keyboard up (MvpBring, MvpBringEmpty).
/// The two crossfade over `durationFast` while the height moves between
/// them on `easeGlide`; with Reduce Motion on the height simply changes
/// and they only crossfade.
///
/// Return sends what was typed, trimmed, through [add]. While it saves the
/// words stay; once saved the field empties and stays open for the next
/// thing. When it couldn't be saved the words stay and [onProblem] hears
/// why, with a way to send them again. Return on an empty field, or the
/// field losing focus while empty, closes it back to the Add tile. An
/// empty list starts with the Add tile too (Caleb, Dec 8).
class BringAddTile extends StatefulWidget {
  const BringAddTile({
    super.key,
    required this.add,
    required this.onProblem,
    this.maxLength,
  });

  final Future<BringProblem?> Function(String label) add;
  final void Function(BringProblem problem, VoidCallback retry) onProblem;
  final int? maxLength;

  @override
  State<BringAddTile> createState() => _BringAddTileState();
}

class _BringAddTileState extends State<BringAddTile> {
  final _words = TextEditingController();
  final _focus = FocusNode();
  bool _open = false;
  bool _saving = false;

  bool get _blank => _words.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    _words.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (!_focus.hasFocus && _blank && !_saving) _close();
  }

  void _close() {
    if (!_open) return;
    setState(() => _open = false);
  }

  void _openField() {
    setState(() => _open = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    final label = _words.text.trim();
    if (label.isEmpty) {
      _focus.unfocus();
      _close();
      return;
    }
    setState(() => _saving = true);
    final problem = await widget.add(label);
    if (!mounted) return;
    setState(() => _saving = false);
    if (problem == null) {
      _words.clear();
    } else {
      widget.onProblem(problem, () {
        if (mounted) unawaited(_submit());
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final grows = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeGlide,
    );
    return AnimatedSize(
      // With Reduce Motion on the height is taken at once, by a curve that
      // jumps: a size motion can't run for no time at all.
      duration: grows.duration,
      curve: grows.moves ? grows.curve : const Threshold(0),
      alignment: AlignmentDirectional.topStart,
      child: KeptSwitcher(
        duration: AppDurations.durationFast,
        // On the glide the list's rows use, so the swap reads as one
        // motion rather than a jump.
        switchInCurve: AppEasing.easeGlide,
        switchOutCurve: AppEasing.easeGlide,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.topStart,
          children: [
            // The one leaving keeps its own height; the size motion clips it.
            for (final gone in previous)
              PositionedDirectional(top: 0, start: 0, end: 0, child: gone),
            ?current,
          ],
        ),
        child: _open
            ? BringFieldTile(
                key: const ValueKey(BringFieldTile),
                controller: _words,
                focusNode: _focus,
                hint: strings.bringAddHint,
                note: strings.bringAddNote,
                maxLength: widget.maxLength,
                onSubmitted: (_) => unawaited(_submit()),
              )
            : AppAddTile(
                key: const ValueKey(AppAddTile),
                label: strings.bringAdd,
                onTap: _openField,
              ),
      ),
    );
  }
}
