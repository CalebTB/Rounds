import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_icon/phone_app_icon.dart';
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

/// Whether this phone can swap its icon, which is whether Settings has
/// its App icon row: an iPhone does, Android doesn't (plus-2 Part B,
/// default 4).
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
