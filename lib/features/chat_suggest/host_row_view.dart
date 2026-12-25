import 'package:material_ui/material_ui.dart';

import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../event/event_when_words.dart';
import 'card_waiting.dart';

/// How the host's "haven't answered" row on an event's chat card looks
/// (V2ChatCardWaiting): on `bg` with radius-md and space-3 in, the faces
/// at `avatar-xs`, "3 haven't answered" in body-strong over a footnote
/// line in `text-muted`, and at the end Nudge 3, a small primary button.
/// Once nudged, the button gives way to a compact mint "Nudged today"
/// chip with its check, and the line says when Nudge comes back.
///
/// Motion 32 on the card: the button settles into the chip over
/// `durationBase` on `easeSettle`, and the line fades over
/// `durationFast`. Words only fade; they never change size. With Reduce
/// Motion on, both crossfade fast.
///
/// At the largest text sizes the button or chip goes under the words
/// (`TextAndEnd`), so the words keep their room.
class HostRowView extends StatelessWidget {
  const HostRowView({
    super.key,
    required this.people,
    required this.sending,
    required this.nudged,
    required this.backAt,
    required this.onNudge,
    required this.onOpen,
    required this.now,
    required this.zone,
  });

  /// Who hasn't answered.
  final List<CardWaitingPerson> people;

  /// The nudges are on their way.
  final bool sending;

  /// Nudged today: the chip in place of the button.
  final bool nudged;

  /// When Nudge comes back, once [nudged]; null reads "tomorrow".
  final DateTime? backAt;

  final VoidCallback onNudge;

  /// Opens Who hasn't.
  final VoidCallback onOpen;

  /// Now, and the phone's zone: whether Nudge comes back today or
  /// tomorrow.
  final DateTime now;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final count = people.length;
    final settle = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final line = nudged ? _againLine(words, context) : words.hostRowAsk;
    final text = Pressable(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            words.hostRowWaiting(count),
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          ),
          KeptSwitcher(
            duration: fade.duration,
            switchInCurve: fade.curve,
            switchOutCurve: fade.curve,
            layoutBuilder: _startAligned,
            child: Text(
              line,
              key: ValueKey(line),
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
        ],
      ),
    );
    final end = KeptSwitcher(
      duration: settle.duration,
      switchInCurve: settle.curve,
      switchOutCurve: settle.curve,
      child: nudged
          // A chip never wraps: at the largest text on a small phone it
          // shrinks to the room it has, as a word too wide for its line
          // does.
          ? FittedBox(
              key: const ValueKey('nudged'),
              fit: BoxFit.scaleDown,
              child: AppChip(
                label: words.hostRowNudgedToday,
                tone: AppChipTone.positive,
                compact: true,
                showCheck: true,
              ),
            )
          : AppButton(
              key: const ValueKey('nudge'),
              label: words.hostRowNudge(count),
              size: AppButtonSize.small,
              loading: sending,
              loadingLabel: words.hostRowNudging,
              onPressed: sending ? null : onNudge,
            ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space3),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            ExcludeSemantics(
              child: AppAvatarStack(
                people: [
                  for (final person in people)
                    (
                      name: person.name,
                      color: AvatarColor.forPerson(person.id),
                      photo: null,
                      id: person.id,
                    ),
                ],
                semanticLabel: words.hostRowWaiting(count),
                size: AvatarSize.xs,
              ),
            ),
            Expanded(
              // Beside the words as the board draws it, which wrap around
              // it; under them only once a word of theirs can't fit.
              child: TextAndEnd(text: text, end: end, endMaxShare: null),
            ),
          ],
        ),
      ),
    );
  }

  /// "You can nudge again tomorrow.", or "… at 9:40 PM." when Nudge comes
  /// back later today on the phone's clock.
  String _againLine(AppLocalizations words, BuildContext context) {
    final back = backAt;
    if (back == null) return words.hostRowAgainTomorrow;
    if (zone.dayOf(back) != zone.dayOf(now)) {
      return words.hostRowAgainTomorrow;
    }
    return words.hostRowAgainAt(
      words.eventClockTime(
        zone.wallClock(back),
        twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
    );
  }

  static Widget _startAligned(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.topStart,
    children: [...previous, ?current],
  );
}
