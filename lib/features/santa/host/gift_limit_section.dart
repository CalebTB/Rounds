import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/santa_failure.dart';
import 'dollars_formatter.dart';

/// Host setup's gift limit (MvpSantaHost): a group of one row, "Gift
/// limit", with the limit at its end in `text-muted`, "$30", typed in
/// place on the phone's number pad. Empty is no limit (decision 2), shown
/// as "None".
///
/// Tapping anywhere on the row puts the cursor in it. It saves when the
/// field is left: the keyboard's done key, a tap outside it, or the screen
/// going. A limit over [maxDollars] is refused before it is sent, and one
/// the server refuses comes back the same way: under the group, with
/// Motion 15 · Field error. Any other problem puts the saved limit back
/// and is handed to [onProblem] for its toast, with a retry that sends the
/// same limit again.
class GiftLimitSection extends StatefulWidget {
  const GiftLimitSection({
    super.key,
    required this.savedDollars,
    required this.maxDollars,
    required this.enabled,
    required this.onSave,
    required this.onProblem,
  });

  /// The limit the server holds, in whole dollars, or null for none.
  final int? savedDollars;

  /// The largest limit (`SantaLimits.budgetMaxDollars`), or null while the
  /// limits haven't loaded, when the server alone decides.
  final int? maxDollars;
  final bool enabled;
  final Future<SantaProblem?> Function(int? dollars) onSave;
  final void Function(SantaProblem problem, VoidCallback retry) onProblem;

  @override
  State<GiftLimitSection> createState() => _GiftLimitSectionState();
}

class _GiftLimitSectionState extends State<GiftLimitSection> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  int _errorCount = 0;
  bool _started = false;

  /// The limit on its way to the server, while it is: leaving the field
  /// again before it lands, as the field turning disabled does, doesn't
  /// send it twice.
  ({int? dollars})? _sending;
  int _sends = 0;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _showSaved();
  }

  @override
  void didUpdateWidget(GiftLimitSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.savedDollars != widget.savedDollars && !_focus.hasFocus) {
      _showSaved();
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    // Leaving the screen with the field open leaves the field: save it.
    if (_focus.hasFocus) _commit(showing: false);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  String _shown(String digits) =>
      AppLocalizations.of(context).santaHostDollars(digits);

  void _showSaved() {
    final saved = widget.savedDollars;
    _text.text = saved == null ? '' : _shown('$saved');
  }

  void _focusChanged() {
    if (!_focus.hasFocus) _commit();
  }

  /// Sends what is typed, unless it is what the server holds or is over
  /// the largest limit. [showing] is false once the screen has gone.
  void _commit({bool showing = true}) {
    final digits = DollarsFormatter.digitsIn(_text.text);
    final dollars = digits.isEmpty ? null : int.tryParse(digits);
    final max = widget.maxDollars;
    final tooHigh =
        digits.isNotEmpty &&
        (dollars == null || (max != null && dollars > max));
    if (tooHigh) {
      if (showing) _refuse();
      return;
    }
    if (showing && _error != null) setState(() => _error = null);
    if (dollars == widget.savedDollars) return;
    if (_sending case (dollars: final sent) when sent == dollars) return;
    _send(dollars, showing: showing);
  }

  Future<void> _send(int? dollars, {bool showing = true}) async {
    final turn = ++_sends;
    _sending = (dollars: dollars);
    final problem = await widget.onSave(dollars);
    if (turn == _sends) _sending = null;
    if (problem == null || !showing || !mounted) return;
    if (problem == SantaProblem.badField) {
      _refuse();
      return;
    }
    _showSaved();
    widget.onProblem(problem, () => _send(dollars));
  }

  void _refuse() {
    final strings = AppLocalizations.of(context);
    final max = widget.maxDollars;
    setState(() {
      _error = max == null
          ? strings.santaHostGiftLimitTooHighNoMax
          : strings.santaHostGiftLimitTooHigh(max);
      _errorCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final enabled = widget.enabled;
    return FieldFeedback(
      errorText: _error,
      errorCount: _errorCount,
      box: AppListGroup(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _focus.requestFocus : null,
            child: MergeSemantics(
              child: AppListRow(
                title: strings.santaHostGiftLimit,
                kind: AppListRowKind.setting,
                trailing: _DollarsInput(
                  controller: _text,
                  focus: _focus,
                  enabled: enabled,
                  formatter: DollarsFormatter(_shown),
                  samples: _samples(strings),
                  onDone: _focus.unfocus,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// What the value's room is measured from: "None", and the largest
  /// limit, or what is saved while the limits load.
  List<String> _samples(AppLocalizations strings) {
    final most = widget.maxDollars ?? widget.savedDollars;
    return [strings.santaHostGiftLimitNone, if (most != null) _shown('$most')];
  }
}

/// The typed limit at the row's end, as wide as the widest of [samples]
/// is drawn, so the row keeps its shape as it is typed; a longer value
/// scrolls in its box.
class _DollarsInput extends StatelessWidget {
  const _DollarsInput({
    required this.controller,
    required this.focus,
    required this.enabled,
    required this.formatter,
    required this.samples,
    required this.onDone,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final bool enabled;
  final TextInputFormatter formatter;
  final List<String> samples;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppTextStyles.body.copyWith(
      color: enabled ? c.textMuted : c.textSubtle,
    );
    return Stack(
      children: [
        for (final sample in samples)
          Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Text(sample, style: style, maxLines: 1),
          ),
        Positioned.fill(
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: controller,
              focusNode: focus,
              enabled: enabled,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [formatter],
              textAlign: TextAlign.end,
              maxLines: 1,
              cursorColor: c.plum,
              style: style,
              onSubmitted: (_) => onDone(),
              onTapOutside: (_) => onDone(),
              decoration: InputDecoration.collapsed(
                hintText: AppLocalizations.of(context).santaHostGiftLimitNone,
                hintStyle: style,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
