import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/appearance/group_theme_providers.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/config/group_limits_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_providers.dart';
import 'group_theme_memory.dart';
import 'group_theme_picks.dart';
import 'group_theme_repository.dart';
import 'prefs_group_theme_memory.dart';
import 'supabase_group_theme_repository.dart';
import 'worn_group_themes.dart';

final groupThemeRepositoryProvider = Provider<GroupThemeRepository>(
  (ref) => SupabaseGroupThemeRepository(Supabase.instance.client),
);

/// The phone's own copy of what each group wears.
final groupThemeMemoryProvider = Provider<GroupThemeMemory>(
  (ref) => const PrefsGroupThemeMemory(),
);

/// That copy as it was when the app started: `main()` reads it before the
/// first frame, so the app opens in the group's theme.
final groupThemesAtStartProvider = Provider<KeptGroupThemes>(
  (ref) => noKeptGroupThemes,
);

/// What fills the app's two theme seams (`core/appearance`) from the
/// groups' picks: what each group wears, and keeping it live.
final List<Override> groupThemeOverrides = [
  groupThemeSourceProvider.overrideWith(
    (ref) => ref.watch(wornGroupThemesProvider),
  ),
  liveGroupThemesProvider.overrideWith(
    (ref) => ref.watch(liveWornGroupThemesProvider),
  ),
];

/// One person's groups' picks, by the group's id. Screens read
/// [groupThemePickProvider]; this is for the providers here, the picker's
/// taps and their tests. Let go once nobody reads it, as when that person
/// signs out.
final groupThemePicksOfProvider = AsyncNotifierProvider.autoDispose
    .family<GroupThemePicks, Map<String, GroupTheme>, String>(
      GroupThemePicks.new,
      retry: noAutomaticRetry,
    );

/// What each group wears on this phone (themes-1): the owner's pick while
/// the group has Rounds+, and the app's own look without it or before
/// anyone has picked. A pick is kept when Rounds+ ends and is worn again
/// when it comes back.
///
/// It answers from the phone's copy until the server has, so the app opens
/// in the right look. When the person changes, that copy is forgotten.
final wornGroupThemesProvider = Provider<WornGroupThemes>((ref) {
  ref.listen(_personIdProvider, (before, now) {
    if (before != null && before != now) unawaited(_forget(ref, before));
  });
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return WornGroupThemes.none;
  final atStart = ref.watch(groupThemesAtStartProvider);
  final kept = atStart.personId == personId
      ? atStart.themes
      : const <String, GroupTheme>{};
  final picks = ref.watch(groupThemePicksOfProvider(personId)).value;
  if (picks == null) return WornGroupThemes(kept, settled: false);
  final themes = <String, GroupTheme>{};
  var settled = true;
  for (final MapEntry(key: groupId, value: theme) in picks.entries) {
    if (theme == GroupTheme.original) continue;
    final hasPlus = ref.watch(groupHasPlusProvider(groupId)).value;
    settled = settled && hasPlus != null;
    final worn = switch (hasPlus) {
      null => kept[groupId],
      true => theme,
      false => null,
    };
    if (worn != null) themes[groupId] = worn;
  }
  return WornGroupThemes(themes, settled: settled);
});

/// What the group's owner picked, by the group's id, for Group settings and
/// the picker. [GroupTheme.original] when nobody has. Null, so neither
/// shows, for a group without Rounds+ (Caleb, Dec 27: a free group sees
/// nothing of it), and until both are known.
final groupThemePickProvider = Provider.autoDispose.family<GroupTheme?, String>(
  (ref, groupId) {
    final personId = ref.watch(_personIdProvider);
    if (personId == null) return null;
    if (ref.watch(groupHasPlusProvider(groupId)).value != true) return null;
    final picks = ref.watch(groupThemePicksOfProvider(personId)).value;
    return picks == null ? null : picks[groupId] ?? GroupTheme.original;
  },
);

/// Whether the picker is still the signed-in person's to use, by the
/// group's id: they own the group and it has Rounds+. Null until known.
final groupThemeCanPickProvider = Provider.autoDispose.family<bool?, String>((
  ref,
  groupId,
) {
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return null;
  final hasPlus = ref.watch(groupHasPlusProvider(groupId)).value;
  if (hasPlus == false) return false;
  final group = ref.watch(crewGroupProvider(groupId)).value;
  if (hasPlus == null || group == null) return null;
  return group.ownerId == personId;
});

/// Picks a theme for a group, as the signed-in person. Gives whether it was
/// saved (`GroupThemePicks.pick`).
final pickGroupThemeProvider =
    Provider<Future<bool> Function(String groupId, GroupTheme theme)>(
      (ref) => (groupId, theme) async {
        final personId = ref.read(_personIdProvider);
        if (personId == null) return false;
        final picks = ref.read(groupThemePicksOfProvider(personId).notifier);
        if (await picks.pick(groupId, theme)) return true;
        // Refused, perhaps: the group may have a new owner by now, or no
        // Rounds+.
        if (ref.mounted) {
          ref
            ..invalidate(crewGroupProvider(groupId))
            ..invalidate(liveGroupLimitsProvider(groupId));
        }
        return false;
      },
    );

/// Keeps what every group wears current while the app is in front
/// (`GroupThemeFade`): the picks, and for the group on screen, when its
/// owner has picked one, its Rounds+.
final liveWornGroupThemesProvider = Provider.autoDispose<void>((ref) {
  ref.watch(_livePicksProvider);
  final personId = ref.watch(_personIdProvider);
  final groupId = ref.watch(currentGroupIdProvider);
  if (personId == null || groupId == null) return;
  final picked = ref.watch(
    groupThemePicksOfProvider(personId).select(
      (picks) =>
          (picks.value?[groupId] ?? GroupTheme.original) != GroupTheme.original,
    ),
  );
  if (picked) ref.watch(liveGroupLimitsProvider(groupId));
});

/// Reads the picks again each time one changes, when the phone starts to
/// hear them, and when the person's groups change: the pick of a group just
/// joined is older than they are in it, so no change tells of it. And
/// writes what the groups wear to the phone.
final _livePicksProvider = Provider.autoDispose<void>((ref) {
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return;
  final picks = groupThemePicksOfProvider(personId);
  // Held while this is, so a read it starts has somewhere to land.
  ref.listen(picks, (_, _) {});
  void readAgain() {
    if (ref.mounted) unawaited(ref.read(picks.notifier).readAgain());
  }

  final changes = ref
      .watch(groupThemeRepositoryProvider)
      .changes()
      .listen((_) => readAgain());
  ref
    ..onDispose(changes.cancel)
    ..listen(
      setupGateProvider.select((status) => status.value?.groupIds.join(',')),
      (_, _) => readAgain(),
    )
    ..listen(wornGroupThemesProvider, (_, worn) {
      if (worn.settled) unawaited(_keep(ref, personId, worn.themes));
    }, fireImmediately: true);
});

final _personIdProvider = Provider<String?>(
  (ref) => ref.watch(currentPersonProvider.select((person) => person?.id)),
);

/// Best effort: when the phone can't write it, the next open shows the
/// app's own look until the server answers.
Future<void> _keep(
  Ref ref,
  String personId,
  Map<String, GroupTheme> themes,
) async {
  try {
    await ref.read(groupThemeMemoryProvider).keep(personId, themes);
  } on Exception {
    return;
  }
}

/// Best effort: what stays is never shown to anyone else, and the next
/// person's takes its place.
Future<void> _forget(Ref ref, String personId) async {
  try {
    await ref.read(groupThemeMemoryProvider).forget(personId);
  } on Exception {
    return;
  }
}
