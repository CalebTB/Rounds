import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'chat_plan_repository.dart';
import 'supabase_chat_plan_repository.dart';

/// Making part of the plan from a chat message, on the server (Chat
/// piece 4). Tests override it with `FakeChatPlanRepository`.
final chatPlanRepositoryProvider = Provider<ChatPlanRepository>(
  (ref) => SupabaseChatPlanRepository(Supabase.instance.client),
);
