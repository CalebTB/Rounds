import '../theme/theme.dart';
import '../widgets/motion/reduce_motion.dart';

/// How long after Home's content first shows, on its first arrival after
/// setup, the after-Home gate's second door opens (tour-1, Builds 3 and
/// Motion 47): once Motion 23's "You're in" toast has risen, stayed its
/// three seconds and slid away, and a beat (`durationBase`) has passed.
///
/// [toastWait] is when the toast starts to rise (`ArrivalSchedule`). With
/// [reduceMotion] the toast comes once Home's crossfade is over, as
/// `ArrivalWelcome` shows it, and its timer runs from when it starts to
/// come in. A toast touched to pause it, or swiped away, isn't followed:
/// the door opens on the toast's own time.
Duration afterSetupWait({
  required Duration toastWait,
  required bool reduceMotion,
}) {
  final comes = reduceMotion ? MotionPlan.fade.duration : toastWait;
  return comes +
      const Duration(seconds: ToastTiming.confirmSeconds) +
      AppDurations.durationFast +
      AppDurations.durationBase;
}
