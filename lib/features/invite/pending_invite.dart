import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The code of the invite someone tapped Join on and hasn't got into yet,
/// or null (Sprint 13). The router reads it: with a profile and no group,
/// it sends them to `AppRoutes.inviteJoining`; Your profile shows no step
/// dots and skips Pay links while it is set. Kept on the phone through
/// `PendingInviteStore`, and read from there before the app starts.
class PendingInvite extends Notifier<String?> {
  @override
  String? build() =>
      throw UnimplementedError('Built in Sprint 13 (invite plumbing).');

  /// Join was tapped on the invite with [code].
  Future<void> set(String code) =>
      throw UnimplementedError('Built in Sprint 13 (invite plumbing).');

  /// Got in, or the invite turned out expired: forget it.
  Future<void> clear() =>
      throw UnimplementedError('Built in Sprint 13 (invite plumbing).');
}

final pendingInviteProvider = NotifierProvider<PendingInvite, String?>(
  PendingInvite.new,
);
