import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'notification_prefs.dart';
import 'notification_prefs_controller.dart';
import 'reminder_tile.dart';

/// Settings' notification choices (MvpSettings): "Notify me about" over
/// its four switches, then, `space-5` down, "Remind me before an event"
/// over the three reminder times, three to a row.
///
/// Each change saves at once; when a save fails it is put back and a
/// problem toast's Retry makes it again. While [enabled] is false, offline,
/// nothing can be changed. On its way it shows skeleton rows after the
/// quiet start; if it can't be read, the section's error with Retry in
/// place of the switches, and the rest of Settings stays.
class SettingsPrefsSection extends ConsumerWidget {
  const SettingsPrefsSection({super.key, required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final prefs = ref.watch(notificationPrefsProvider);
    final value = prefs.value;
    final Widget switches;
    final Widget? times;
    if (value != null) {
      switches = _Switches(prefs: value, enabled: enabled);
      times = _Times(prefs: value, enabled: enabled);
    } else if (prefs.hasError) {
      switches = AppListGroup(
        label: strings.settingsNotifyHeading,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.space4),
            child: ErrorSectionRow(
              title: strings.settingsPrefsLoadFailedTitle,
              message: strings.settingsPrefsLoadFailedMessage,
              retrying: prefs.isLoading,
              onRetry: () => ref.invalidate(notificationPrefsProvider),
            ),
          ),
        ],
      );
      times = null;
    } else {
      switches = QuietStart(
        child: AppListGroup(
          label: strings.settingsNotifyHeading,
          children: [
            for (var i = 0; i < PrefSwitch.values.length; i++)
              SkeletonRow(index: i, avatar: false),
          ],
        ),
      );
      times = null;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space5,
      children: [switches, ?times],
    );
  }
}

class _Switches extends ConsumerWidget {
  const _Switches({required this.prefs, required this.enabled});

  final NotificationPrefs prefs;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    void set(PrefSwitch which, bool on) => _save(
      context,
      () => ref.read(notificationPrefsProvider.notifier).setSwitch(which, on),
    );
    return AppListGroup(
      label: strings.settingsNotifyHeading,
      children: [
        for (final which in PrefSwitch.values)
          AppListRow(
            title: _title(strings, which),
            subtitle: _detail(strings, which),
            kind: AppListRowKind.setting,
            trailing: AppSwitch(
              value: prefs.isOn(which),
              semanticLabel: _title(strings, which),
              onChanged: enabled ? (on) => set(which, on) : null,
            ),
          ),
      ],
    );
  }

  static String _title(AppLocalizations s, PrefSwitch which) => switch (which) {
    PrefSwitch.eventReminders => s.settingsEventReminders,
    PrefSwitch.rsvpNudges => s.settingsRsvpNudges,
    PrefSwitch.chatMessages => s.settingsChatMessages,
    PrefSwitch.balanceReminders => s.settingsBalanceReminders,
  };

  static String _detail(AppLocalizations s, PrefSwitch which) =>
      switch (which) {
        PrefSwitch.eventReminders => s.settingsEventRemindersDetail,
        PrefSwitch.rsvpNudges => s.settingsRsvpNudgesDetail,
        PrefSwitch.chatMessages => s.settingsChatMessagesDetail,
        PrefSwitch.balanceReminders => s.settingsBalanceRemindersDetail,
      };
}

class _Times extends ConsumerWidget {
  const _Times({required this.prefs, required this.enabled});

  final NotificationPrefs prefs;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    void set(LeadTime time, bool on) => _save(
      context,
      () => ref.read(notificationPrefsProvider.notifier).setLeadTime(time, on),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Semantics(
            header: true,
            child: Text(
              strings.settingsLeadHeading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        AppTileGrid(
          columns: LeadTime.values.length,
          semanticLabel: strings.settingsLeadLabel,
          tiles: [
            for (final time in LeadTime.values)
              ReminderTile(
                label: switch (time) {
                  LeadTime.week => strings.settingsLeadWeek,
                  LeadTime.day => strings.settingsLeadDay,
                  LeadTime.hours => strings.settingsLeadHours,
                },
                picked: prefs.leadTimes.contains(time),
                onTap: enabled
                    ? () => set(time, !prefs.leadTimes.contains(time))
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// Runs a [change]; when it fails, a problem toast says so and its Retry
/// runs it again.
void _save(BuildContext context, Future<void> Function() change) {
  final toasts = ToastHost.of(context);
  final failed = AppLocalizations.of(context).settingsSaveFailed;
  Future<void> run() async {
    try {
      await change();
    } catch (_) {
      toasts.show(AppToastMessage.problem(failed, onRetry: run));
    }
  }

  unawaited(run());
}
