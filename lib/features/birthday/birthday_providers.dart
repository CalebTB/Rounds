import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import 'birthday_models.dart';
import 'birthday_repository.dart';
import 'card/birthday_card_opener.dart';
import 'data/supabase_birthday_repository.dart';

/// Where birthday plans, notes and cards come from: the server (Part A).
/// Tests override it with `FakeBirthdayRepository`.
final birthdayRepositoryProvider = Provider<BirthdayRepository>(
  (ref) => SupabaseBirthdayRepository(Supabase.instance.client),
);

/// What Home shows above Coming up in a group, read again for whoever
/// signs in next.
final homeBirthdaysProvider = FutureProvider.family<List<HomeBirthday>, String>(
  (ref, groupId) {
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return ref.watch(birthdayRepositoryProvider).homeBirthdays(groupId);
  },
);

/// The open plans the signed-in person can see in a group.
final openBirthdayPlansProvider =
    FutureProvider.family<List<BirthdayPlan>, String>((ref, groupId) {
      ref.watch(currentPersonProvider.select((person) => person?.id));
      return ref.watch(birthdayRepositoryProvider).openPlans(groupId);
    });

/// One plan.
final birthdayPlanProvider = FutureProvider.family<BirthdayPlan, String>((
  ref,
  planId,
) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(birthdayRepositoryProvider).plan(planId);
});

/// One plan's notes, oldest first.
final birthdayNotesProvider = FutureProvider.family<List<BirthdayNote>, String>(
  (ref, planId) {
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return ref.watch(birthdayRepositoryProvider).notes(planId);
  },
);

/// The signed-in person's cards, newest first.
final myBirthdayCardsProvider = FutureProvider<List<BirthdayCard>>((ref) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(birthdayRepositoryProvider).myCards();
});

/// Opens a card over what is on screen (Part D's).
final birthdayCardOpenerProvider = Provider<BirthdayCardOpener>(
  (ref) => const BirthdayCardOpener(),
);
