import 'package:flutter/foundation.dart';

/// The `sms:` link that opens the phone's own Messages with [body] typed
/// and no one chosen yet, for Invite to group's Text it (Sprint 13).
///
/// iPhone reads the body after `sms:&body=`, Android after `sms:?body=`.
/// The body is percent-encoded by hand, as url_launcher asks for any
/// scheme but `http` and `https`: `Uri`'s own query encoding would turn
/// each space into a `+`, which Messages shows as it is.
Uri inviteTextMessage(String body, {TargetPlatform? platform}) {
  final encoded = 'body=${Uri.encodeComponent(body)}';
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS => Uri.parse('sms:&$encoded'),
    _ => Uri.parse('sms:?$encoded'),
  };
}
