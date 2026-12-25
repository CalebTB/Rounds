import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';

/// The people whose birthday has a card on Home in [groupId] now
/// (`homeBirthdays`: a friend's heads-up, day before and day, and your own
/// card on your birthday). While one shows, Coming up's birthday row
/// leaves that birthday out, so it isn't on Home twice (Builds 7 and 16,
/// as `V2BdayHomeDay` draws it). Empty while they are read.
final plannedBirthdayPeopleProvider = Provider.autoDispose
    .family<Set<String>, String>((ref, groupId) {
      final birthdays =
          ref.watch(homeBirthdaysProvider(groupId)).value ??
          const <HomeBirthday>[];
      final me = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      return {
        for (final birthday in birthdays)
          ?switch (birthday) {
            HeadsUp(:final plan) ||
            LastCall(:final plan) ||
            FriendToday(:final plan) => plan.personId,
            YourCard() => me,
          },
      };
    });
