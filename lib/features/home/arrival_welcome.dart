import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Motion 23's last part, on the first Home after starting or joining a
/// group: once Home has risen in and the tab bar has slid up, the toast
/// "You're in The Usuals" rises `space-4` and fades in, on `easeSettle` in
/// `durationBase` (decision 18), and the phone's success haptic marks it
/// landing: iPhone's success pattern, Android's confirm (decision 21).
///
/// With Reduce Motion on, Home crossfades in as one piece and the toast
/// still shows, once the crossfade is over; the toast host fades it in, and
/// the haptic comes when that fade is done.
///
/// Wrap Home's content in it. It plays when the content first shows, if
/// [play], after [toastWait] (`ArrivalSchedule`); never again after that.
class ArrivalWelcome extends StatefulWidget {
  const ArrivalWelcome({
    super.key,
    required this.play,
    required this.groupName,
    required this.toastWait,
    required this.child,
  });

  final bool play;
  final String groupName;
  final Duration toastWait;
  final Widget child;

  @override
  State<ArrivalWelcome> createState() => _ArrivalWelcomeState();
}

class _ArrivalWelcomeState extends State<ArrivalWelcome> {
  bool _started = false;
  Timer? _wait;
  Timer? _landing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.play) return;
    final toasts = ToastHost.maybeOf(context);
    final message = AppToastMessage.confirm(
      AppLocalizations.of(context).homeNewYoureIn(widget.groupName),
      entrance: AppToastEntrance.settle,
    );
    final fades = ReduceMotion.isOn(context);
    // How long the toast takes to come in, as the toast host moves it.
    final comingIn = fades
        ? MotionPlan.fade.duration
        : AppDurations.durationBase;
    _wait = Timer(fades ? MotionPlan.fade.duration : widget.toastWait, () {
      toasts?.show(message);
      _landing = Timer(
        comingIn,
        () => unawaited(HapticFeedback.successNotification()),
      );
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _landing?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
