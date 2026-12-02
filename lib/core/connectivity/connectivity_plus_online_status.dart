import 'package:connectivity_plus/connectivity_plus.dart';

import 'online_status.dart';

/// [OnlineStatus] on `connectivity_plus`: online while the phone has any
/// connection (Wi-Fi, mobile data, ethernet, a VPN), offline when it has
/// none. A phone that can't say reads as online, so nothing waits on a
/// question with no answer; the request itself then tells.
class ConnectivityPlusOnlineStatus implements OnlineStatus {
  ConnectivityPlusOnlineStatus([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnline() async {
    try {
      return _online(await _connectivity.checkConnectivity());
    } on Exception {
      return true;
    }
  }

  @override
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_online).distinct();

  /// The plugin says none alone when there is no connection.
  static bool _online(List<ConnectivityResult> results) =>
      !results.every((result) => result == ConnectivityResult.none);
}
