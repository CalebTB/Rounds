import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'search_controller.dart';
import 'search_repository.dart';
import 'search_state.dart';
import 'supabase_search_repository.dart';

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SupabaseSearchRepository(Supabase.instance.client),
);

/// One group's search page, by the group's id. It lives while the page
/// is open: a new search starts empty (no recent searches, plan "Not
/// yet").
final searchControllerProvider = NotifierProvider.autoDispose
    .family<SearchController, SearchState, String>(SearchController.new);
