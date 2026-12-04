import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'invite_preview.dart';
import 'invite_repository.dart';

/// The real `invite_preview` reader. Tests override it.
final inviteRepositoryProvider = Provider<InviteRepository>(
  (ref) => throw UnimplementedError('Built in Sprint 13 (invite screens).'),
);

/// What the invite with a code shows, looked up each time the link opens.
final invitePreviewProvider = FutureProvider.autoDispose
    .family<InvitePreview, String>(
      (ref, code) => ref.watch(inviteRepositoryProvider).preview(code),
    );
