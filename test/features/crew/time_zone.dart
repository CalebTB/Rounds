// Sets the time zone the test's "phone" is in, so a test can show that the
// phone's own zone picks the day an instant falls on (.claude/rules/
// tests.md: "Control the clock, the time zone and randomness in tests").
//
// Dart reads the zone from the process's TZ setting each time it turns an
// instant into a local time, and has no way to set it, so this sets it
// through the C library, as `TZ=... flutter test` would, and puts it back
// when the test ends.
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Whether this machine can change the zone in-process (macOS and Linux).
final bool canSetTimeZone = Platform.isMacOS || Platform.isLinux;

/// Puts the test in [zone], a POSIX time zone such as `CST6` (six hours
/// behind UTC, no daylight saving) or `NZST-12` (twelve hours ahead), until
/// the test ends.
void useTimeZone(String zone) {
  final before = Platform.environment['TZ'];
  _setTimeZone(zone);
  addTearDown(() => _setTimeZone(before));
}

final DynamicLibrary _libc = DynamicLibrary.process();

final _malloc = _libc
    .lookupFunction<
      Pointer<Uint8> Function(IntPtr),
      Pointer<Uint8> Function(int)
    >('malloc');
final _free = _libc
    .lookupFunction<
      Void Function(Pointer<Uint8>),
      void Function(Pointer<Uint8>)
    >('free');
final _setenv = _libc
    .lookupFunction<
      Int32 Function(Pointer<Uint8>, Pointer<Uint8>, Int32),
      int Function(Pointer<Uint8>, Pointer<Uint8>, int)
    >('setenv');
final _unsetenv = _libc
    .lookupFunction<
      Int32 Function(Pointer<Uint8>),
      int Function(Pointer<Uint8>)
    >('unsetenv');
final _tzset = _libc.lookupFunction<Void Function(), void Function()>('tzset');

void _setTimeZone(String? zone) {
  final name = _cString('TZ');
  try {
    if (zone == null) {
      _unsetenv(name);
    } else {
      final value = _cString(zone);
      try {
        _setenv(name, value, 1);
      } finally {
        _free(value);
      }
    }
  } finally {
    _free(name);
  }
  _tzset();
}

/// [text] as a C string, which the caller frees.
Pointer<Uint8> _cString(String text) {
  final bytes = text.codeUnits;
  final memory = _malloc(bytes.length + 1);
  memory.asTypedList(bytes.length + 1)
    ..setAll(0, bytes)
    ..[bytes.length] = 0;
  return memory;
}
