import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/state/no_retry.dart';
import 'invite_preview.dart';
import 'invite_repository.dart';
import 'supabase_invite_repository.dart';

/// The real `invite_preview` reader. Tests override it.
final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => SupabaseInviteRepository(Supabase.instance.client),
);

/// What the invite with a code shows, looked up each time the link opens.
final invitePreviewProvider = FutureProvider.autoDispose
    .family<InvitePreview, String>(
      (ref, code) => ref.watch(inviteRepositoryProvider).preview(code),
      // Try again is the person's: a refused code isn't asked again alone.
      retry: noAutomaticRetry,
    );
