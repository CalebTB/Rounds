import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_repeat.dart';
import 'event_form.dart';
import 'repeat_tile.dart';
import 'repeat_words.dart';

/// What Custom opens on when the event doesn't repeat in a way of its own
/// yet: every 3 weeks, as MvpCreateRepeatsCustom draws it.
const _customToStart = EventRepeat(RepeatUnit.week, 3);

/// Repeats (MvpCreateRepeats, MvpCreateRepeatsCustom): a sheet titled
/// "Repeats", "The next one is added after each event." under it, and six
/// tiles, two per row (`AppTileGrid`). A pick sets [form]'s repeat at
/// once, and the Repeats row behind takes it (Motion 19); the sheet stays
/// up until it is closed, as the board's has no Done.
///
/// Each tile's second line is worked out from the form's day
/// (`RepeatWords.repeatTileNote`). Custom opens a Days, Weeks, Months
/// switch and an Every stepper under the grid (`Unfold`), from 1 to
/// [everyMax] (`repeat_every_max`), or with no top while that loads.
Future<void> showRepeatsSheet(
  BuildContext context,
  EventForm form, {
  required int? everyMax,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.eventRepeatsTitle,
    subtitle: strings.eventRepeatsNote,
    builder: (_) => RepeatsPicker(form: form, everyMax: everyMax),
  );
}

/// The sheet's tiles and, under Custom, its switch and stepper.
class RepeatsPicker extends StatefulWidget {
  const RepeatsPicker({super.key, required this.form, required this.everyMax});

  final EventForm form;
  final int? everyMax;

  @override
  State<RepeatsPicker> createState() => _RepeatsPickerState();
}

class _RepeatsPickerState extends State<RepeatsPicker> {
  /// The tile picked. Custom stays picked while its stepper passes a
  /// preset, such as every 1 week, rather than jumping to that tile.
  late RepeatPick _pick = RepeatPick.of(widget.form.repeat);

  /// Custom's own repeat, kept while another tile is picked, so going back
  /// to Custom finds it as it was left.
  late EventRepeat _custom = _pick == RepeatPick.custom
      ? widget.form.repeat!
      : _clamped(_customToStart);

  EventRepeat _clamped(EventRepeat repeat) {
    final most = widget.everyMax;
    return most == null || repeat.every <= most
        ? repeat
        : EventRepeat(repeat.unit, most);
  }

  void _pickTile(RepeatPick pick) {
    setState(() => _pick = pick);
    widget.form.pickRepeat(pick == RepeatPick.custom ? _custom : pick.preset);
  }

  void _changeCustom(EventRepeat repeat) {
    setState(() => _custom = repeat);
    widget.form.pickRepeat(repeat);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final day = widget.form.day;
    final custom = _pick == RepeatPick.custom;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppTileGrid(
          exclusive: true,
          semanticLabel: strings.eventRepeatsTitle,
          tiles: [
            for (final pick in RepeatPick.values)
              RepeatTile(
                title: strings.repeatTileTitle(pick),
                note: strings.repeatTileNote(
                  pick,
                  day: day,
                  custom: pick == RepeatPick.custom && custom ? _custom : null,
                ),
                picked: pick == _pick,
                onTap: () => _pickTile(pick),
              ),
          ],
        ),
        Unfold(
          open: custom,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space2,
              children: [
                AppViewSwitch<RepeatUnit>(
                  semanticLabel: strings.eventRepeatUnitLabel,
                  picked: _custom.unit,
                  options: [
                    for (final unit in customRepeatUnits)
                      AppChoiceOption(
                        value: unit,
                        label: strings.repeatUnitWord(unit),
                      ),
                  ],
                  onPicked: (unit) =>
                      _changeCustom(EventRepeat(unit, _custom.every)),
                ),
                AppStepper(
                  label: strings.eventRepeatEvery,
                  value: _custom.every,
                  min: 1,
                  max: widget.everyMax,
                  spokenValue: strings.repeatValue(_custom),
                  fewerLabel: strings.stepperFewer,
                  moreLabel: strings.stepperMore,
                  onChanged: (every) =>
                      _changeCustom(EventRepeat(_custom.unit, every)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
