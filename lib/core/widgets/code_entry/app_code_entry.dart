import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';
import 'code_box.dart';
import 'code_boxes_row.dart';
import 'code_entry_status.dart';
import 'code_formatter.dart';
import 'code_line.dart';

/// The 6-digit sign-in code (MvpCode, MvpCodeWrong, MvpCodeExpired;
/// Motion 4 · Code entry): six boxes, typed on the phone's own number
/// keyboard, with the line under them.
///
/// One real text field sits over the boxes, unseen. Tapping the boxes
/// focuses it; it is marked as a one-time code, so iPhone offers the code
/// from Mail above the keyboard; a pasted code fills all six. Screen
/// readers find that one field, named [label], and not the boxes.
///
/// At the sixth digit it calls [onComplete] by itself. The screen then sets
/// [status] to `checking` while it checks, and to `wrong` or `accepted`
/// with the answer. Wrong, the digits stay in `danger` rings, the row
/// shakes once, the phone gives its error tap and [errorText] is read out;
/// the next key starts again from the first box and a delete clears all
/// six ([onChanged] hears it, for the screen to set [status] back to
/// `entering`). The wrong code is selected whole in the field, so the
/// phone's keyboard puts the next key in its place itself: keys typed fast
/// after it, or all at once, are each kept, in order. From the sixth digit
/// no key changes the code until the screen answers, so each code is
/// checked once. Accepted, the boxes turn mint one after another, the
/// phone gives its success tap and the keyboard goes down.
///
/// The words come from the screen: [helperText] while typing, and while a
/// check is quick; [checkingText] with the loader once a check has taken
/// `LoadingTiming.quietFor`; [errorText] and [acceptedText].
///
/// Motion from the tokens only: the ring moves on in `durationFast` on
/// `easeSettle`, the shake runs `durationBase` on `easeGlide`, the mint
/// wave waits `durationStagger` a box. With Reduce Motion on nothing moves
/// or scales: the rings, the digits and the lines crossfade in
/// `durationFast`, all at once.
class AppCodeEntry extends StatefulWidget {
  const AppCodeEntry({
    super.key,
    required this.label,
    required this.onComplete,
    this.status = CodeEntryStatus.entering,
    this.onChanged,
    this.controller,
    this.focusNode,
    this.autofocus = false,
    this.helperText,
    this.checkingText,
    this.errorText,
    this.acceptedText,
  });

  /// What screen readers call the field, such as "6-digit code".
  final String label;

  /// Called with the code when its sixth digit is typed or pasted.
  final ValueChanged<String> onComplete;
  final CodeEntryStatus status;

  /// Called with the digits after every change.
  final ValueChanged<String>? onChanged;

  /// The digits, for a screen that clears them, as Send a new code does.
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool autofocus;

  final String? helperText;
  final String? checkingText;
  final String? errorText;
  final String? acceptedText;

  @override
  State<AppCodeEntry> createState() => _AppCodeEntryState();
}

class _AppCodeEntryState extends State<AppCodeEntry>
    with SingleTickerProviderStateMixin {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  late final _formatter = CodeFormatter(
    locked: () => _locked,
    startsOver: () => _wrongShown,
  );

  late final AnimationController _shake = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationBase,
  );

  /// Left, right, left, right, each swing eased, back to the middle.
  static final Animatable<double> _swings = () {
    const points = [0.0, ...MotionAmounts.codeShake, 0.0];
    return TweenSequence<double>([
      for (var i = 0; i < points.length - 1; i++)
        TweenSequenceItem(
          tween: Tween(
            begin: points[i],
            end: points[i + 1],
          ).chain(CurveTween(curve: AppEasing.easeGlide)),
          weight: 1,
        ),
    ]);
  }();

  /// Whether a key has been pressed since the code was found wrong.
  bool _typedSinceWrong = false;

  /// Whether the sixth digit has gone to [AppCodeEntry.onComplete] this
  /// frame, before the screen's `checking` can arrive: it locks the field
  /// until then.
  bool _handedOver = false;

  /// The code last found wrong, kept selected while it shows.
  String? _wrongCode;

  /// Whether the check has run past `LoadingTiming.quietFor`.
  bool _slow = false;
  Timer? _quiet;

  CodeEntryStatus get _status => widget.status;

  bool get _wrongShown => _status == CodeEntryStatus.wrong && !_typedSinceWrong;

  bool get _locked =>
      _handedOver ||
      _status == CodeEntryStatus.checking ||
      _status == CodeEntryStatus.accepted ||
      _status == CodeEntryStatus.unavailable;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
    _focus.addListener(_focusChanged);
    if (_status == CodeEntryStatus.checking) _startQuiet();
  }

  @override
  void didUpdateWidget(AppCodeEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)
        ?..removeListener(_changed)
        ..removeListener(_focusChanged);
      _focus
        ..addListener(_changed)
        ..addListener(_focusChanged);
    }
    if (_status != oldWidget.status) _arrived(_status);
  }

  /// The screen's answer has come: what each status brings with it.
  void _arrived(CodeEntryStatus status) {
    _typedSinceWrong = false;
    _quiet?.cancel();
    _slow = false;
    switch (status) {
      case CodeEntryStatus.checking:
        _startQuiet();
      case CodeEntryStatus.wrong:
        _selectWrongCode();
        if (!ReduceMotion.isOn(context)) _shake.forward(from: 0);
        unawaited(HapticFeedback.errorNotification());
        _announceError();
      case CodeEntryStatus.accepted:
        unawaited(HapticFeedback.successNotification());
        _focus.unfocus();
      case CodeEntryStatus.unavailable:
        _focus.unfocus();
      case CodeEntryStatus.entering:
        break;
    }
  }

  /// Selects the wrong code whole, so the keyboard's next key takes its
  /// place and a delete takes it all, on the keyboard's own copy as well as
  /// the field's. Starting over by changing the text instead would leave
  /// keys typed in the next few milliseconds building on the old code.
  void _selectWrongCode() {
    final code = _wrongCode = _controller.text;
    if (code.isEmpty) return;
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: code.length,
    );
  }

  /// A new keyboard connection starts from the field's own text.
  void _focusChanged() {
    if (_focus.hasFocus) _formatter.resync();
  }

  void _startQuiet() {
    _quiet = Timer(LoadingTiming.quietFor, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  /// A wrong code is said at once, over the digit the phone is reading
  /// out (MvpCodeWrong's `role="alert"`).
  void _announceError() {
    final error = widget.errorText;
    if (error == null) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        error,
        Directionality.of(context),
        assertiveness: Assertiveness.assertive,
      ),
    );
  }

  @override
  void dispose() {
    _quiet?.cancel();
    _controller.removeListener(_changed);
    _focus
      ..removeListener(_changed)
      ..removeListener(_focusChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _changed() {
    final value = _controller.value;
    final end = value.text.length;
    final selection = value.selection;
    if (_wrongShown && value.text == _wrongCode) {
      // The wrong code stays selected whole, wherever the field is tapped.
      if (selection.start != 0 || selection.end != end) _selectWrongCode();
    } else if (selection.isCollapsed && selection.baseOffset != end) {
      // The caret stays after the last digit, wherever the field is tapped.
      _controller.selection = TextSelection.collapsed(offset: end);
    }
    setState(() {});
  }

  void _typed(String code) {
    if (_status == CodeEntryStatus.wrong) {
      setState(() => _typedSinceWrong = true);
    }
    widget.onChanged?.call(code);
    if (code.length == ComponentAmounts.codeDigits) {
      _handedOver = true;
      // By the end of the frame the screen's answer, `checking`, has come,
      // and holds the lock from then.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _handedOver = false);
      });
      widget.onComplete(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _controller.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (context, row) => Transform.translate(
            offset: Offset(_swings.evaluate(_shake), 0),
            child: row,
          ),
          child: Stack(
            children: [
              ExcludeSemantics(
                child: CodeBoxesRow(
                  code: code,
                  looks: [
                    for (var i = 0; i < ComponentAmounts.codeDigits; i++)
                      _lookOf(context, i, code),
                  ],
                  caretAt: _focus.hasFocus ? _next(code) : null,
                  lookAfter: _lookAfter,
                ),
              ),
              Positioned.fill(child: _field()),
            ],
          ),
        ),
        CodeLine(kind: _lineKind, text: _lineText),
      ],
    );
  }

  /// The box the next digit goes in, while one can be typed.
  int? _next(String code) {
    if (_locked || _wrongShown) return null;
    if (code.length >= ComponentAmounts.codeDigits) return null;
    return code.length;
  }

  CodeBoxLook _lookOf(BuildContext context, int box, String code) {
    final c = context.colors;
    switch (_status) {
      case CodeEntryStatus.accepted:
        return CodeBoxLook(ground: c.mintTint, ring: c.mint, ink: c.mintInk);
      case CodeEntryStatus.unavailable:
        return CodeBoxLook(ground: c.fill, ring: c.fill, ink: c.text);
      case CodeEntryStatus.wrong when _wrongShown:
        return CodeBoxLook(ground: c.surface, ring: c.danger, ink: c.text);
      case CodeEntryStatus.entering ||
          CodeEntryStatus.checking ||
          CodeEntryStatus.wrong:
        // MvpCode marks the first box before anything is typed; after
        // that, the next box only while the keyboard is up.
        final marked = _next(code) == box && (_focus.hasFocus || code.isEmpty);
        return CodeBoxLook(
          ground: c.surface,
          ring: marked ? c.plum : c.fill,
          ink: c.text,
        );
    }
  }

  /// The right code's wave: each box `durationStagger` after the one
  /// before it, or all at once with Reduce Motion on.
  Duration _lookAfter(int box) {
    if (_status != CodeEntryStatus.accepted || ReduceMotion.isOn(context)) {
      return Duration.zero;
    }
    return AppDurations.durationStagger * box;
  }

  CodeLineKind get _lineKind {
    switch (_status) {
      case CodeEntryStatus.checking when _slow:
        return CodeLineKind.checking;
      case CodeEntryStatus.wrong when _wrongShown:
        return CodeLineKind.wrong;
      case CodeEntryStatus.accepted:
        return CodeLineKind.accepted;
      case CodeEntryStatus.unavailable:
        return CodeLineKind.none;
      case CodeEntryStatus.entering ||
          CodeEntryStatus.checking ||
          CodeEntryStatus.wrong:
        return CodeLineKind.helper;
    }
  }

  String? get _lineText => switch (_lineKind) {
    CodeLineKind.none => null,
    CodeLineKind.helper => widget.helperText,
    CodeLineKind.checking => widget.checkingText,
    CodeLineKind.wrong => widget.errorText,
    CodeLineKind.accepted => widget.acceptedText,
  };

  /// The one real field, over the boxes and unseen. It still takes taps,
  /// the phone's own text menu (Paste) and the screen reader.
  Widget _field() {
    return Opacity(
      opacity: 0,
      alwaysIncludeSemantics: true,
      child: MergeSemantics(
        child: Semantics(
          label: widget.label,
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              enabled: _status != CodeEntryStatus.unavailable,
              readOnly: _status == CodeEntryStatus.accepted,
              autofocus: widget.autofocus,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              inputFormatters: [_formatter],
              onChanged: _typed,
              showCursor: false,
              style: AppTextStyles.title2,
              decoration: const InputDecoration.collapsed(hintText: null),
            ),
          ),
        ),
      ),
    );
  }
}
