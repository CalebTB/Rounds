import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'field_box.dart';
import 'field_feedback.dart';
import 'field_value_line.dart';
import 'max_code_points.dart';

/// One line of typed input with its label inside the field (TextField
/// README), or several lines with [multiline].
///
/// Empty, the label rests in the middle; on focus or once there is a value
/// it floats to the top and the value sits under it in `body-strong`. The
/// 2px ring is `fill` at rest, `plum` when focused and `danger` with an
/// error, changing in `durationFast`. The field grows with the text size.
///
/// When an error appears the field shakes once and the error drops in
/// (Motion 15 · Field error + fix). Raise [errorCount] on each failed try
/// to shake it again.
///
/// You provide the label, the value, the keyboard and the error. Validate
/// when the field loses focus or the form is sent, not on every key.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.inputFormatters,
    this.maxLength,
    this.errorText,
    this.errorCount = 0,
    this.errorRing = false,
    this.errorIsValue = true,
    this.helperText,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.valueMovesLayout = true,
    this.multiline = false,
    this.note = false,
    this.leading,
  });

  /// A noun ("Event name", "Email"), never an example value.
  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;

  /// Turn both off for a code, which the keyboard must not "fix" or
  /// suggest words for.
  final bool autocorrect;
  final bool enableSuggestions;

  /// Shape what is typed: digits only, upper case.
  final List<TextInputFormatter>? inputFormatters;

  /// The most characters it takes, counted as the server counts them (code
  /// points). No counter shows. Null for no limit.
  final int? maxLength;

  /// What is wrong and how to fix it. Shown in place of [helperText].
  final String? errorText;

  /// How many tries have failed. Raise it on each one and the field shakes
  /// again, even with the same [errorText].
  final int errorCount;

  /// The `danger` ring with no line of its own, for a field in a group
  /// that says what is wrong once, under the whole group (the birthday on
  /// MvpProfile). An [errorText] still shows its line.
  final bool errorRing;

  /// Whether [errorText] is about what is typed, and rings the field in
  /// `danger`. Off for a problem that isn't the value's, as "Too many
  /// tries" isn't the address's (MvpEmailLimit): the line shows in
  /// `danger` and the ring stays as it would be without it.
  final bool errorIsValue;

  /// One line under the field. For a disabled field, say why.
  final String? helperText;
  final bool enabled;
  final bool obscureText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// In place of the keyboard key's own move (next field, or close the
  /// keyboard), for a next field that isn't typed in, such as a picker.
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;

  /// Whether what is typed counts when a layout asks how narrow the field
  /// can be, as a day or a year does. Off for a field that should never
  /// move while someone types, the first name beside the avatar: the value
  /// scrolls sideways in its box, so a word of it is never broken.
  final bool valueMovesLayout;

  /// Several lines, for a note (MvpCreate's "Note to guests"): the value
  /// wraps and the field grows as it is typed, the keyboard has a return
  /// key that starts a new line, and [keyboardType] and [textInputAction]
  /// default to the multi-line ones. Off, it is one line that scrolls
  /// sideways.
  final bool multiline;

  /// A free-text note as a wish list draws it (MvpSantaIn, "Things you'd
  /// like"): [multiline], at least twice `field-min` tall with `space-3`
  /// above and below, the label always at the top, and what is typed in
  /// `body`, as words someone writes rather than a value they set.
  final bool note;

  /// At the start of the box, before the label and the value: a pay
  /// link's letter tile (MvpPay). Not for a [note].
  final Widget? leading;

  bool get _multiline => multiline || note;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget.enabled;
    final max = widget.maxLength;
    final formatters = [
      ...?widget.inputFormatters,
      if (max != null) MaxCodePointsFormatter(max),
    ];
    final input = Material(
      type: MaterialType.transparency,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: enabled,
        keyboardType:
            widget.keyboardType ??
            (widget._multiline ? TextInputType.multiline : null),
        textInputAction:
            widget.textInputAction ??
            (widget._multiline ? TextInputAction.newline : null),
        autofillHints: widget.autofillHints,
        textCapitalization: widget.textCapitalization,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        inputFormatters: formatters.isEmpty ? null : formatters,
        obscureText: widget.obscureText,
        autofocus: widget.autofocus,
        onChanged: widget.onChanged,
        onEditingComplete: widget.onEditingComplete,
        onSubmitted: widget.onSubmitted,
        maxLines: widget._multiline ? null : 1,
        cursorColor: c.plum,
        style: (widget.note ? AppTextStyles.body : AppTextStyles.bodyStrong)
            .copyWith(color: enabled ? c.text : c.textSubtle),
        decoration: const InputDecoration.collapsed(hintText: null),
      ),
    );
    return FieldFeedback(
      errorText: widget.errorText,
      errorCount: widget.errorCount,
      helperText: widget.helperText,
      box: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? _focus.requestFocus : null,
          child: FieldBox(
            label: widget.label,
            value: FieldValueLine(
              counts: widget.valueMovesLayout,
              input: input,
            ),
            floated:
                widget.note || _focus.hasFocus || _controller.text.isNotEmpty,
            tall: widget.note,
            leading: widget.leading,
            focused: _focus.hasFocus,
            hasError:
                (widget.errorText != null && widget.errorIsValue) ||
                widget.errorRing,
            enabled: enabled,
          ),
        ),
      ),
    );
  }
}
