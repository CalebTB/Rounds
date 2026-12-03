import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/bring_failure.dart';
import 'bring_field_tile.dart';

/// The last cell of the bring list's tiles: the Add tile, which a tap
/// turns into the Add field in its place, with the keyboard up
/// (MvpBring, MvpBringEmpty).
///
/// Return sends what was typed, trimmed, through [add]. While it saves the
/// words stay; once saved the field empties and stays open for the next
/// thing. When it couldn't be saved the words stay and [onProblem] hears
/// why, with a way to send them again. Return on an empty field, or the
/// field losing focus while empty, closes it back to the Add tile.
///
/// With [alwaysOpen], as on an empty list, the field shows from the start
/// and doesn't close.
class BringAddTile extends StatefulWidget {
  const BringAddTile({
    super.key,
    required this.add,
    required this.onProblem,
    this.alwaysOpen = false,
    this.maxLength,
  });

  final Future<BringProblem?> Function(String label) add;
  final void Function(BringProblem problem, VoidCallback retry) onProblem;
  final bool alwaysOpen;
  final int? maxLength;

  @override
  State<BringAddTile> createState() => _BringAddTileState();
}

class _BringAddTileState extends State<BringAddTile> {
  final _words = TextEditingController();
  final _focus = FocusNode();
  late bool _open = widget.alwaysOpen;
  bool _saving = false;

  bool get _blank => _words.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(BringAddTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list stopped being empty: the field stays only while in use.
    if (oldWidget.alwaysOpen && !widget.alwaysOpen) {
      _open = _focus.hasFocus || !_blank;
    } else if (widget.alwaysOpen) {
      _open = true;
    }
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
    if (widget.alwaysOpen || !_open) return;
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
    if (!_open) {
      return AppAddTile(label: strings.bringAdd, onTap: _openField);
    }
    return BringFieldTile(
      controller: _words,
      focusNode: _focus,
      hint: strings.bringAddHint,
      note: strings.bringAddNote,
      maxLength: widget.maxLength,
      onSubmitted: (_) => unawaited(_submit()),
    );
  }
}
