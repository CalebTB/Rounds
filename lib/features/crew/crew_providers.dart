import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/ids/id_maker_provider.dart';
import '../../core/state/no_retry.dart';
import 'crew_group.dart';
import 'crew_repository.dart';
import 'group_invite.dart';
import 'group_photo_store.dart';
import 'supabase_crew_repository.dart';
import 'supabase_group_photo_store.dart';
import '../../core/photos/photo_link_renewal.dart';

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

/// Whether anything in a group is still owed on, by the group's id: Group
/// settings turns its owner's Delete group off while it is (Caleb, Dec 10).
/// Asked each time Group settings opens and on a pull down; owner only.
final groupOwedProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, groupId) => ref.watch(crewRepositoryProvider).hasUnpaidShares(groupId),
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

/// The group photos in Storage.
final groupPhotoStoreProvider = Provider<GroupPhotoStore>(
  (ref) => SupabaseGroupPhotoStore(
    Supabase.instance.client,
    ref.watch(idMakerProvider),
  ),
);

/// A link to the group photo at a path, kept while anything shows it and
/// for as long as the app runs after, so every tile of one photo loads
/// from one link. A new photo has a new path, so it gets a new link. The
/// link is made again when the app comes back after [photoLinkRenewAfter]
/// (`photoLinkRenewalProvider`), before it runs out.
final groupPhotoLinkProvider = FutureProvider.family<Uri, String>((ref, path) {
  ref.watch(photoLinkRenewalProvider);
  return ref.watch(groupPhotoStoreProvider).link(path);
}, retry: noAutomaticRetry);
