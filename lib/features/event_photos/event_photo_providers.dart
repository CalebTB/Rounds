import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'event_photo_store.dart';
import 'phone_photo_shrinker.dart';
import 'photo_shrinker.dart';
import 'supabase_event_photo_store.dart';

/// Where photos picked on this phone go.
final eventPhotoStoreProvider = Provider<EventPhotoStore>(
  (ref) => SupabaseEventPhotoStore(Supabase.instance.client),
);

/// What makes them smaller first.
final photoShrinkerProvider = Provider<PhotoShrinker>(
  (ref) => const PhonePhotoShrinker(),
);
