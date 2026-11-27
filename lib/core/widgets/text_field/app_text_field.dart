import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'field_label.dart';
import 'field_note.dart';

/// One line of typed input with its label inside the field (TextField
/// README).
///
/// Empty, the label rests in the middle; on focus or once there is a value
/// it floats to the top and the value sits under it in `body-strong`. The
/// 2px ring is `fill` at rest, `plum` when focused and `danger` with an
/// error, changing in `durationFast`. The field grows with the text size.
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
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.obscureText = false,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  /// A noun ("Event name", "Email"), never an example value.
  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;

  /// What is wrong and how to fix it. Shown in place of [helperText].
  final String? errorText;

  /// One line under the field. For a disabled field, say why.
  final String? helperText;
  final bool enabled;
  final bool obscureText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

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

  bool get _floated => _focus.hasFocus || _controller.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget.enabled;
    final error = widget.errorText;
    final helper = widget.helperText;
    final ring = !enabled
        ? c.fill
        : error != null
        ? c.danger
        : _focus.hasFocus
        ? c.plum
        : c.fill;
    final radius = BorderRadius.circular(AppRadii.radiusMd);
    final labelInk = c.textSubtle;

    final field = AnimatedContainer(
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
      constraints: const BoxConstraints(minHeight: AppSizes.fieldMin),
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space1,
      ),
      decoration: BoxDecoration(
        color: enabled ? c.surface : c.fill,
        borderRadius: radius,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: ring, width: Hairlines.ring),
      ),
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FieldLabelFace(
                text: widget.label,
                style: AppTextStyles.label.copyWith(color: labelInk),
                shown: _floated,
                hiddenOffset: const Offset(0, MotionAmounts.fieldLabelTravel),
              ),
              Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  enabled: enabled,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  textCapitalization: widget.textCapitalization,
                  obscureText: widget.obscureText,
                  autofocus: widget.autofocus,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  maxLines: 1,
                  cursorColor: c.plum,
                  style: AppTextStyles.bodyStrong.copyWith(
                    color: enabled ? c.text : c.textSubtle,
                  ),
                  decoration: const InputDecoration.collapsed(hintText: null),
                ),
              ),
            ],
          ),
          FieldLabelFace(
            text: widget.label,
            style: AppTextStyles.body.copyWith(color: labelInk),
            shown: !_floated,
            hiddenOffset: const Offset(0, -MotionAmounts.fieldLabelTravel),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _focus.requestFocus : null,
            child: field,
          ),
        ),
        if (error != null)
          FieldNote.error(error)
        else if (helper != null)
          FieldNote.helper(helper),
      ],
    );
  }
}
