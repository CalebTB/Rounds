import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../birthday_models.dart';
import '../birthday_providers.dart';

/// The friends whose birthday has a card on Home in [groupId] now
/// (`homeBirthdays`: the heads-up, the day before and the day). While one
/// shows, Coming up's birthday row leaves that birthday out, so it isn't
/// on Home twice (Builds 7). Empty while they are read.
final plannedBirthdayPeopleProvider = Provider.family<Set<String>, String>((
  ref,
  groupId,
) {
  final birthdays =
      ref.watch(homeBirthdaysProvider(groupId)).value ??
      const <HomeBirthday>[];
  return {
    for (final birthday in birthdays)
      ?switch (birthday) {
        HeadsUp(:final plan) ||
        LastCall(:final plan) ||
        FriendToday(:final plan) => plan.personId,
        YourCard() => null,
      },
  };
});
