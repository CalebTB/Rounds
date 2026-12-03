import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/state/no_retry.dart';
import '../money/money_providers.dart';
import '../money/pay_links.dart';
import 'supabase_you_repository.dart';
import 'you_profile.dart';
import 'you_repository.dart';

/// What Your profile and Edit profile read and save your profile through.
final youRepositoryProvider = Provider<YouRepository>(
  (ref) => SupabaseYouRepository(Supabase.instance.client),
);

/// Your own profile, for Your profile. Invalidate it after a save.
final youProfileProvider = FutureProvider.autoDispose<YouProfile>((ref) {
  final me = ref.watch(currentPersonProvider)?.id;
  if (me == null) throw const YouFailure(YouProblem.unreachable);
  return ref.watch(youRepositoryProvider).profile(me);
}, retry: noAutomaticRetry);

/// Everything Edit profile starts from: your profile, your birth year, the
/// birthday reminders switch and your pay links, read together.
typedef EditProfileStart = ({
  YouProfile profile,
  int? birthYear,
  bool birthdayReminders,
  PayLinks payLinks,
});

/// Edit profile's values as they are now, read fresh each time it opens.
final editProfileStartProvider = FutureProvider.autoDispose<EditProfileStart>((
  ref,
) async {
  final me = ref.watch(currentPersonProvider)?.id;
  if (me == null) throw const YouFailure(YouProblem.unreachable);
  final you = ref.watch(youRepositoryProvider);
  final money = ref.watch(moneyRepositoryProvider);
  final (profile, birthYear, reminders, links) = await (
    you.profile(me),
    you.birthYear(),
    you.birthdayRemindersOn(),
    money.payLinks(me),
  ).wait;
  return (
    profile: profile,
    birthYear: birthYear,
    birthdayReminders: reminders,
    payLinks: links,
  );
}, retry: noAutomaticRetry);
