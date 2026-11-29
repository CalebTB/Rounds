import 'dart:math';

/// A fresh random id in the form the server's `uuid` columns take: a
/// version 4 UUID, its 122 random bits from [random], the phone's secure
/// source unless a test gives its own.
///
/// For an id the phone picks before it saves, so sending the same thing
/// again names the same row (Sprint 2, decision 23: a new event's id).
/// Features make one through `IdMaker`, not with this directly.
String randomUuid([Random? random]) {
  final source = random ?? Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) source.nextInt(256)];
  // The version, 4, in the high half of byte 6, and the variant, binary
  // 10, in the top two bits of byte 8 (RFC 9562, section 5.4).
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = [
    for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
