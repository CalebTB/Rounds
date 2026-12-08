/// How an invite code is written for people to read (Sprint 16): an
/// eight-character code as two groups of four, "ABCD EFGH"; a six-character
/// one, from before, as it is. Copying and links use the plain code; the
/// Join field and `join_group` ignore the space.
abstract final class InviteCodeText {
  /// The length of a code written in two groups.
  static const grouped = 8;

  /// [code] as people read it.
  static String shown(String code) => code.length == grouped
      ? '${code.substring(0, grouped ~/ 2)} ${code.substring(grouped ~/ 2)}'
      : code;
}
