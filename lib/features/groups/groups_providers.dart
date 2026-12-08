import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'groups_repository.dart';
import 'last_group_store.dart';
import 'no_saved_groups_store.dart';
import 'saved_groups_store.dart';
import 'supabase_groups_repository.dart';

/// What the group selector reads the person's groups through.
final groupsRepositoryProvider = Provider<GroupsRepository>(
  (ref) => SupabaseGroupsRepository(Supabase.instance.client),
);

/// The last list of the person's groups, kept on the phone for opening
/// offline: the phone's storage, told by `main.dart`. Until told it keeps
/// nothing, so a test never waits on the phone's storage.
final savedGroupsStoreProvider = Provider<SavedGroupsStore>(
  (ref) => const NoSavedGroupsStore(),
);

/// The group the person last had selected, kept on the phone: the
/// phone's storage, told by `main.dart`. Until told it keeps nothing.
final lastGroupStoreProvider = Provider<LastGroupStore>(
  (ref) => const NoLastGroupStore(),
);
