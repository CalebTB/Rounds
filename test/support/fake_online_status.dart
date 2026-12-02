import 'dart:async';

import 'package:rounds/core/connectivity/online_status.dart';

/// Whether the phone is online, as the test sets it: online unless made
/// otherwise. Setting [online] to a new value tells [changes], as the
/// phone does when it loses or finds its connection.
class FakeOnlineStatus implements OnlineStatus {
  FakeOnlineStatus({bool online = true}) : _online = online;

  bool _online;
  final _changes = StreamController<bool>.broadcast();

  bool get online => _online;

  set online(bool value) {
    if (value == _online) return;
    _online = value;
    _changes.add(value);
  }

  @override
  Future<bool> isOnline() async => _online;

  @override
  Stream<bool> get changes => _changes.stream;
}
