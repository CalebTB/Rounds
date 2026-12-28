import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_icon/phone_app_icon.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/timing.dart';
import '../groups/my_groups.dart';
import 'app_icon_choice.dart';
import 'app_icon_pass.dart';
import 'app_icon_repository.dart';
import 'supabase_app_icon_repository.dart';

/// What the picker asks the server through.
final appIconRepositoryProvider = Provider<AppIconRepository>(
  (ref) => SupabaseAppIconRepository(Supabase.instance.client),
);

/// Whether this phone can swap its icon: an iPhone does, Android doesn't
/// (plus-2 Part B, default 4). One that can't has no App icon row.
final appIconOfferedProvider = FutureProvider<bool>(
  (ref) => ref.watch(phoneAppIconProvider).canChange(),
);

/// Whether the signed-in person may pick an icon, asked again each time
/// something starts to watch it: a pass that runs out sends nothing, so
/// the picker asks as it opens.
final appIconPassProvider = FutureProvider.autoDispose<AppIconPass>((
  ref,
) async {
  final groups = await ref.watch(myGroupsProvider.future);
  if (groups.isEmpty) return AppIconPass.none;
  final current = ref.watch(currentGroupIdProvider);
  final withPlus = await ref
      .watch(appIconRepositoryProvider)
      .groupsWithPlus([for (final group in groups) group.groupId])
      .timeout(LoadingTiming.giveUpAfter);
  String? name;
  for (final group in groups) {
    if (!withPlus.contains(group.groupId)) continue;
    name ??= group.name;
    if (group.groupId == current) name = group.name;
  }
  return AppIconPass(groupName: name);
}, retry: noAutomaticRetry);

/// Whether Settings has its App icon row: on a phone that can swap its
/// icon, once any one of the person's groups has Rounds+ (hidden-1, Builds
/// 2; Caleb, Dec 25 and 27, 2026). Without it nothing says there are icons
/// to pick.
///
/// It answers from what the phone remembers of each group
/// (`groupHasPlusProvider`), so the row is there as Settings opens, and a
/// phone that knows of none shows no row. [liveAppIconShownProvider] keeps
/// it current.
final appIconShownProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(appIconOfferedProvider).value != true) return false;
  var shown = false;
  // Every group is asked, not only those up to the first yes: a later one
  // has its answer ready when an earlier one's Rounds+ ends.
  for (final groupId in _groupIds(ref)) {
    if (ref.watch(groupHasPlusProvider(groupId)).value ?? false) shown = true;
  }
  return shown;
});

/// Keeps [appIconShownProvider] current while something watches it
/// (`WhileShown`): Rounds+ starting in one of the person's groups, or
/// ending in the last that had it, shows by itself.
///
/// The picker watches it too, so [appIconPassProvider] is asked again when
/// a group's answer changes: the line under the icons names a group that
/// still has Rounds+, and the picker leaves once none does.
final liveAppIconShownProvider = Provider.autoDispose<void>((ref) {
  if (ref.watch(appIconOfferedProvider).value != true) return;
  for (final groupId in _groupIds(ref)) {
    ref
      ..watch(liveGroupLimitsProvider(groupId))
      ..listen(groupHasPlusProvider(groupId), (before, now) {
        final had = before?.value;
        if (had != null && now.value != null && now.value != had) {
          ref.invalidate(appIconPassProvider);
        }
      });
  }
});

/// The signed-in person's groups, by id. None until they are read.
List<String> _groupIds(Ref ref) => [
  for (final group in ref.watch(myGroupsProvider).value ?? const [])
    group.groupId,
];

/// The icon on this phone now.
///
/// [pick] shows the new one at once and puts the old one back if the
/// phone refuses, which throws. A swap that the phone made but answered
/// with an error counts as made. An icon the phone names that this version
/// doesn't know reads as Standard.
class AppIconPicked extends AsyncNotifier<AppIconChoice> {
  bool _changing = false;

  @override
  Future<AppIconChoice> build() async {
    final name = await ref.watch(phoneAppIconProvider).current();
    return AppIconChoice.named(name) ?? AppIconChoice.standard;
  }

  /// Swaps the phone's icon to [choice]. Does nothing while another swap
  /// runs, or when [choice] is on already.
  Future<void> pick(AppIconChoice choice) async {
    if (_changing) return;
    _changing = true;
    try {
      // Known already on the picker; the return to Standard may ask
      // before anything has read the phone.
      final before = state.value ?? await future;
      if (before == choice) return;
      state = AsyncData(choice);
      final phone = ref.read(phoneAppIconProvider);
      try {
        await phone.change(choice.phoneName);
      } catch (_) {
        // The phone can answer with an error after it has swapped the
        // icon (seen in the iOS 26.3 simulator, when its own message
        // failed to show). What it wears now is the truth.
        if (await phone.current() == choice.phoneName) return;
        if (ref.mounted) state = AsyncData(before);
        rethrow;
      }
    } finally {
      _changing = false;
    }
  }
}

final appIconPickedProvider =
    AsyncNotifierProvider<AppIconPicked, AppIconChoice>(AppIconPicked.new);
