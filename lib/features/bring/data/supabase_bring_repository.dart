import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/bring_list.dart';
import '../models/slot.dart';
import 'bring_repository.dart';

/// CONTRACT STUB: the data builder replaces this file.
class SupabaseBringRepository implements BringRepository {
  SupabaseBringRepository(this._client);

  // ignore: unused_field
  final SupabaseClient _client;

  @override
  Future<BringList> load(String eventId, {required String personId}) =>
      throw UnimplementedError();

  @override
  Future<Slot> add(String eventId, String label) => throw UnimplementedError();

  @override
  Future<Slot> claim(String slotId) => throw UnimplementedError();

  @override
  Future<void> undo(String slotId) => throw UnimplementedError();

  @override
  Future<void> remove(String slotId) => throw UnimplementedError();
}
