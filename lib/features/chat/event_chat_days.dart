import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/group_limits_providers.dart';
import 'chat_providers.dart';

/// Which event's chat: the event's group, null for a one-off, and when the
/// event ends, null while its day isn't picked.
typedef EventChatOf = ({String? groupId, DateTime? endsAt});

/// How many days after its event a chat is kept, and how many days before
/// the last one it says it clears soon. [warnDays] is null for a chat kept
/// `chat_keep_days`, which counts down from the day after its event
/// (MvpChatAfter).
typedef EventChatDays = ({int keepDays, int? warnDays});

/// How long one event's chat is kept (photos-2, Part A): `chat_keep_days`,
/// or the month its group's Rounds+ gives. The one place the chat's
/// notice, the phone's copy of the chat and the past event's note ask, so
/// they never disagree with each other or with the server's
/// `event_chat_keep_days`.
///
/// A one-off has no group, so its chat has `app_config`'s days. While the
/// group's limits load it says nothing. When they can't be read it gives
/// `app_config`'s days, unless the phone remembers the group with Rounds+
/// (`groupHasPlusProvider`): then it can't say, rather than say 7 days of
/// a chat kept 30.
///
/// Watching it keeps the group's limits current ([liveGroupLimitsProvider]),
/// so it is for a screen that shows the days. To ask once, read
/// [eventChatDaysNowProvider].
final eventChatDaysProvider = Provider.autoDispose
    .family<AsyncValue<EventChatDays>, EventChatOf>((ref, chat) {
      if (chat.groupId case final groupId?) {
        ref.watch(liveGroupLimitsProvider(groupId));
      }
      return ref.watch(eventChatDaysNowProvider(chat));
    });

/// [eventChatDaysProvider]'s answer from the group's limits as they were
/// last read, asking the server for nothing more once they are.
final eventChatDaysNowProvider = Provider.autoDispose
    .family<AsyncValue<EventChatDays>, EventChatOf>((ref, chat) {
      final free = ref
          .watch(chatLimitsProvider)
          .whenData((limits) => (keepDays: limits.keepDays, warnDays: null));
      final groupId = chat.groupId;
      if (groupId == null) return free;
      final limits = ref.watch(groupLimitsProvider(groupId));
      if (limits.value?.eventChat case final keep?) {
        final month = keep.monthFor(chat.endsAt);
        return AsyncData((
          keepDays: month?.keepDays ?? keep.keepDays,
          warnDays: month?.warnDays,
        ));
      }
      if (limits case AsyncError(:final error, :final stackTrace)) {
        final hadPlus = ref.watch(groupHasPlusProvider(groupId)).value ?? false;
        return hadPlus ? AsyncError(error, stackTrace) : free;
      }
      return const AsyncLoading();
    });
