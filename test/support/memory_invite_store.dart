import 'package:rounds/features/invite/pending_invite_store.dart';

/// An invite code kept in memory, standing in for the phone's preferences.
class MemoryInviteStore implements PendingInviteStore {
  MemoryInviteStore([this.code]);

  String? code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> write(String code) async => this.code = code;

  @override
  Future<void> clear() async => code = null;
}
