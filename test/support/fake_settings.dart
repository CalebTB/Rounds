import 'dart:async';

import 'package:rounds/features/settings/account_repository.dart';
import 'package:rounds/features/settings/help_mail.dart';
import 'package:rounds/features/settings/notification_prefs.dart';
import 'package:rounds/features/settings/settings_repository.dart';

/// Notification choices in memory, everything on until changed. It
/// records every row saved; while [hold] is set each call waits on it;
/// [loadFailure] and [saveFailure] make reads or saves throw them.
class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({NotificationPrefs? prefs})
    : current = prefs ?? NotificationPrefs.allOn;

  /// The row as the server has it.
  NotificationPrefs current;

  /// Every row saved, in order.
  final saved = <NotificationPrefs>[];

  int reads = 0;
  Object? loadFailure;
  Object? saveFailure;
  Completer<void>? hold;

  @override
  Future<NotificationPrefs> prefs() async {
    reads++;
    await hold?.future;
    final failure = loadFailure;
    if (failure != null) throw failure;
    return current;
  }

  @override
  Future<void> save(NotificationPrefs prefs) async {
    await hold?.future;
    final failure = saveFailure;
    if (failure != null) throw failure;
    saved.add(prefs);
    current = prefs;
  }
}

/// The account on a fake server: [deleteAccount] records itself in
/// [calls], shared with the photo store so a test can check the order,
/// or throws [failure]. While [hold] is set it waits on it first.
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({List<String>? calls}) : calls = calls ?? [];

  final List<String> calls;
  Object? failure;
  Completer<void>? hold;

  int get deletes => calls.where((c) => c == 'delete_account').length;

  @override
  Future<void> deleteAccount() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
    calls.add('delete_account');
  }
}

/// The phone's mail app: records each address written to, and answers
/// [opens].
class FakeHelpMail implements HelpMail {
  final written = <String>[];
  bool opens = true;

  @override
  Future<bool> write(String address) async {
    written.add(address);
    return opens;
  }
}
