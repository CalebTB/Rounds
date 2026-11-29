import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// The caret in the box the next digit goes in (Motion 4 · Code entry,
/// `.m-caret`): a `text` bar, round at the ends, as tall as a digit's line,
/// shown for the first half of each `durationLoader` and hidden for the
/// second (`steps(1)`).
///
/// It blinks with Reduce Motion on too, as the phone's own caret does:
/// nothing moves or scales.
class CodeCaret extends StatefulWidget {
  const CodeCaret({super.key});

  @override
  State<CodeCaret> createState() => _CodeCaretState();
}

class _CodeCaretState extends State<CodeCaret> {
  late final Timer _blink;
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    _blink = Timer.periodic(
      AppDurations.durationLoader ~/ 2,
      (_) => setState(() => _shown = !_shown),
    );
  }

  @override
  void dispose() {
    _blink.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _shown ? 1 : 0,
      child: Container(
        width: Hairlines.caret,
        decoration: BoxDecoration(
          color: context.colors.text,
          borderRadius: BorderRadius.circular(AppRadii.radiusPill),
        ),
      ),
    );
  }
}
