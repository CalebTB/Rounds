import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/freshness.dart';
import '../../../core/theme/theme.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import 'home_friend_today_card.dart';
import 'home_heads_up_card.dart';
import 'home_last_call_card.dart';
import 'home_your_card_card.dart';

/// The birthday cards' place in Home's list, above Coming up (V2BdayHome,
/// V2BdayHomeLast, V2BdayHomeToday, V2BdayHomeDay): one card for each of
/// [groupId]'s [HomeBirthday]s, soonest first, `space-2` apart, with
/// [padding] around them. Nothing stands in its place while they load,
/// when the read fails, or when there are none, so Home draws as before.
///
/// They are read again when the app comes back to the front or the day
/// turns. Each card is its part's: B's friends' cards, E's your own.
class HomeBirthdaySlot extends ConsumerWidget {
  const HomeBirthdaySlot({
    super.key,
    required this.groupId,
    this.padding = EdgeInsets.zero,
  });

  final String groupId;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(homeBirthdaysProvider(groupId)),
    );
    final birthdays =
        ref.watch(homeBirthdaysProvider(groupId)).value ??
        const <HomeBirthday>[];
    if (birthdays.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          for (final birthday in birthdays)
            switch (birthday) {
              HeadsUp() => HomeHeadsUpCard(birthday: birthday),
              LastCall() => HomeLastCallCard(birthday: birthday),
              FriendToday() => HomeFriendTodayCard(birthday: birthday),
              YourCard() => HomeYourCardCard(birthday: birthday),
            },
        ],
      ),
    );
  }
}
