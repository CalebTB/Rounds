import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/clock/time_zone_provider.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/tab_switch.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../groups/selector/one_off_mark.dart';
import '../../manage/ask_first_sheet.dart';
import '../../manage/manage_leave_row.dart';
import '../my_one_offs.dart';
import '../one_off.dart';
import '../one_off_words.dart';
import '../one_offs_providers.dart';

/// This one-off, in Your profile while you are inside it (V2OneOffSettings,
/// Sprint 17; there is no Settings tab since Caleb's Dec 12 call): the
/// one-off, its mark, its name and "Hosted by Maya · Sat, Dec 5", opening
/// its Event tab; Mute this one-off; and Leave this one-off, which asks
/// first. A guest can leave at any time; its host only once it is over,
/// and until then the row isn't there.
///
/// Mute moves at once and moves back, with a problem toast, when it
/// doesn't save. Once a leave lands the app goes to the selected group,
/// or to Join or start a group with none (`MyOneOffs.leave`).
class OneOffSettingsThis extends ConsumerStatefulWidget {
  const OneOffSettingsThis({super.key, required this.eventId});

  final String eventId;

  @override
  ConsumerState<OneOffSettingsThis> createState() => _OneOffSettingsThisState();
}

class _OneOffSettingsThisState extends ConsumerState<OneOffSettingsThis> {
  bool _leaving = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.watch(myOneOffsProvider);
    final oneOff = ref.read(myOneOffsProvider.notifier).of(widget.eventId);
    final now = ref.watch(clockProvider).now();
    final canLeave = oneOff != null && (!oneOff.isHost || oneOff.isOverAt(now));
    return AppListGroup(
      label: strings.oneOffSettingsThis,
      children: [
        AppListRow(
          leading: const OneOffMark.row(),
          title: oneOff?.title ?? '',
          subtitle: _line(strings, oneOff),
          onTap: () => TabSwitch.of(context).open(AppRoutes.oneOffEvent),
        ),
        AppListRow(
          title: strings.oneOffMuteTitle,
          subtitle: strings.oneOffMuteDetail,
          kind: AppListRowKind.setting,
          trailing: AppSwitch(
            value: oneOff?.muted ?? false,
            semanticLabel: strings.oneOffMuteTitle,
            onChanged: oneOff == null ? null : _mute,
          ),
        ),
        if (canLeave)
          ManageLeaveRow(
            label: strings.oneOffLeave,
            leaving: _leaving,
            onTap: () => _leave(oneOff),
          ),
      ],
    );
  }

  /// "Hosted by Maya · Sat, Dec 5", "You're hosting · Sat, Dec 5", or
  /// the day alone while the host's name isn't in.
  String? _line(AppLocalizations strings, OneOff? oneOff) {
    if (oneOff == null) return null;
    final day = oneOffDayWords(
      startsAt: oneOff.startsAt,
      startsOn: oneOff.startsOn,
      zone: ref.watch(phoneTimeZoneProvider),
      locale: Localizations.localeOf(context).toString(),
    );
    final people = ref.watch(eventPeopleProvider(widget.eventId)).value;
    final host = people?.where((person) => person.isHost).firstOrNull;
    final hosting = oneOff.isHost
        ? strings.eventYoureHosting
        : host == null
        ? null
        : strings.eventHostedBy(host.displayName);
    if (hosting == null) return day;
    return day == null ? hosting : strings.oneOffSettingsLine(hosting, day);
  }

  Future<void> _mute(bool muted) async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final oneOffs = ref.read(myOneOffsProvider.notifier);
    Future<void> send() async {
      try {
        await oneOffs.setMuted(widget.eventId, muted);
      } catch (_) {
        toasts?.show(
          AppToastMessage.problem(strings.oneOffMuteFailed, onRetry: send),
        );
      }
    }

    await send();
  }

  Future<void> _leave(OneOff oneOff) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final oneOffs = ref.read(myOneOffsProvider.notifier);
    final yes = await askFirst(
      context,
      title: strings.oneOffLeaveAskTitle(oneOff.title),
      message: oneOff.isHost
          ? strings.oneOffLeaveAskHost
          : strings.oneOffLeaveAskGuest,
      confirmLabel: strings.oneOffLeaveConfirm,
    );
    if (!yes || !mounted) return;
    Future<void> send() async {
      if (mounted) setState(() => _leaving = true);
      try {
        await oneOffs.leave(widget.eventId);
      } catch (_) {
        if (mounted) setState(() => _leaving = false);
        toasts?.show(
          AppToastMessage.problem(strings.oneOffLeaveFailed, onRetry: send),
        );
      }
    }

    await send();
  }
}
