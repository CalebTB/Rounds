import 'package:supabase_flutter/supabase_flutter.dart';

import 'settings_failure.dart';

/// Runs one of Settings' requests, turning whatever goes wrong into a
/// [SettingsFailure] told apart by SQLSTATE alone.
Future<T> settingsCall<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on SettingsFailure {
    rethrow;
  } on PostgrestException catch (error) {
    throw SettingsFailure(settingsFailureKindForCode(error.code));
  } on FormatException {
    // An answer that can't be read.
    throw const SettingsFailure(SettingsFailureKind.refused);
  } on TypeError {
    throw const SettingsFailure(SettingsFailureKind.refused);
  } on StateError {
    // Not the one row it should be.
    throw const SettingsFailure(SettingsFailureKind.refused);
  } on Exception {
    // No answer: no connection, or the request failed on its way.
    throw const SettingsFailure(SettingsFailureKind.unreachable);
  }
}
