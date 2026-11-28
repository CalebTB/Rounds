import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'crew_group.dart';
import 'crew_repository.dart';
import 'group_invite.dart';
import 'supabase_crew_repository.dart';

/// What the crew screens and the setup gate read the crew through.
final crewRepositoryProvider = Provider<CrewRepository>(
  (ref) => SupabaseCrewRepository(Supabase.instance.client),
);

/// A group with its active members, by the group's id. The signed-in
/// person's group id is `currentGroupIdProvider` (`lib/core/setup/`).
///
/// A pull down refreshes it with `ref.refresh(crewGroupProvider(id).future)`,
/// which throws when the refresh fails. While it refreshes, and after a
/// failed refresh, `.value` is still what was on screen: show it, and only
/// show the error state when there is no value at all.
final crewGroupProvider = FutureProvider.autoDispose.family<CrewGroup, String>(
  (ref, groupId) => ref.watch(crewRepositoryProvider).group(groupId),
  retry: noAutomaticRetry,
);

/// A group's live invite, by the group's id: the one there is, or a fresh
/// one good for 7 days. Each time Invite to group opens it is asked again,
/// so an invite that ran out while the screen was closed is replaced.
final groupInviteProvider = FutureProvider.autoDispose
    .family<GroupInvite, String>(
      (ref, groupId) => ref.watch(crewRepositoryProvider).invite(groupId),
      retry: noAutomaticRetry,
    );
