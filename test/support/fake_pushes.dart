import 'dart:async';

import 'package:rounds/core/pushes/device_repository.dart';
import 'package:rounds/core/pushes/notify_ask_store.dart';
import 'package:rounds/core/pushes/push_messages.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/pushes/push_target.dart';

/// The phone's notification permission, as the test sets it. [request]
/// moves it to [afterRequest] and counts the prompts shown.
class FakePushPermission implements PushPermission {
  FakePushPermission({
    this.state = PushPermissionState.askable,
    this.afterRequest = PushPermissionState.allowed,
  });

  PushPermissionState state;

  /// Where the phone's prompt leaves it: what the person answers.
  PushPermissionState afterRequest;

  /// How many times the phone's own prompt was asked for.
  int requests = 0;

  @override
  Future<PushPermissionState> status() async => state;

  @override
  Future<PushPermissionState> request() async {
    requests++;
    if (state == PushPermissionState.askable) state = afterRequest;
    return state;
  }

  /// How many times the phone's Settings page for Rounds was opened.
  int settingsOpened = 0;

  /// Where the person leaves it in the phone's Settings, if they change it.
  PushPermissionState? afterSettings;

  @override
  Future<void> openSettings() async {
    settingsOpened++;
    state = afterSettings ?? state;
  }
}

/// Whether Allow notifications was answered, kept in memory. By default
/// it was, as on every phone already past it, so a test of something else
/// opens on the tabs.
class FakeNotifyAskStore implements NotifyAskStore {
  FakeNotifyAskStore({this.wasAsked = true});

  bool wasAsked;
  int marks = 0;

  @override
  Future<bool> asked() async => wasAsked;

  @override
  Future<void> markAsked() async {
    marks++;
    wasAsked = true;
  }
}

/// One register or forget the app sent.
typedef DeviceCall = ({
  String action,
  String token,
  PushPlatform? platform,
  String? timeZone,
});

/// This phone's token on the server, recorded in [calls]. Set [failWith]
/// to make every call throw it.
class FakeDeviceRepository implements DeviceRepository {
  final calls = <DeviceCall>[];
  Object? failWith;

  /// Completes [forget] only when this does, when set.
  Completer<void>? holdForget;

  /// Called as each forget arrives, before it answers.
  void Function()? onForget;

  /// The app version each register sent, in order (Chat piece 2): null
  /// for one sent without it.
  final appVersions = <String?>[];

  List<DeviceCall> get registers =>
      calls.where((call) => call.action == 'register').toList();

  List<DeviceCall> get forgets =>
      calls.where((call) => call.action == 'forget').toList();

  @override
  Future<void> register({
    required String token,
    required PushPlatform platform,
    required String timeZone,
    String? appVersion,
  }) async {
    appVersions.add(appVersion);
    calls.add((
      action: 'register',
      token: token,
      platform: platform,
      timeZone: timeZone,
    ));
    final failure = failWith;
    if (failure != null) throw failure;
  }

  @override
  Future<void> forget(String token) async {
    calls.add((action: 'forget', token: token, platform: null, timeZone: null));
    onForget?.call();
    final failure = failWith;
    if (failure != null) throw failure;
    await holdForget?.future;
  }
}

/// A push service the test drives: a [currentToken], and pushes arriving
/// and tapped when the test sends them.
class FakePushMessages implements PushMessages {
  FakePushMessages({
    this.currentToken = 'token-1',
    this.platform = PushPlatform.ios,
    this.opened,
  });

  String? currentToken;

  /// The push whose tap opened the app from closed.
  PushTarget? opened;

  @override
  final PushPlatform platform;

  final _tokens = StreamController<String>.broadcast();
  final _taps = StreamController<PushTarget>.broadcast();
  final _arrivals = StreamController<PushArrival>.broadcast();

  /// The push service replaced the phone's token with [token].
  void newToken(String token) {
    currentToken = token;
    _tokens.add(token);
  }

  /// A push about [target] was tapped while the app was in the background.
  void tap(PushTarget target) => _taps.add(target);

  /// [arrival] came in while the app is open.
  void arrive(PushArrival arrival) => _arrivals.add(arrival);

  @override
  Future<String?> token() async => currentToken;

  @override
  Stream<String> get tokenChanges => _tokens.stream;

  @override
  Future<PushTarget?> openedApp() async => opened;

  @override
  Stream<PushTarget> get taps => _taps.stream;

  @override
  Stream<PushArrival> get arrivals => _arrivals.stream;
}
