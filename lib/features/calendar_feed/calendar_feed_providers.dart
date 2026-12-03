import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'calendar_feed_repository.dart';
import 'supabase_calendar_feed_repository.dart';

/// What Calendar feed reads and changes your feed through.
final calendarFeedRepositoryProvider = Provider<CalendarFeedRepository>(
  (ref) => SupabaseCalendarFeedRepository(Supabase.instance.client),
);
