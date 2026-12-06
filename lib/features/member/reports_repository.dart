/// Reports to the Rounds team. Only this knows the `reports` table. The
/// team reads them in the Supabase dashboard; the reporter can read their
/// own, and nobody else can.
abstract interface class ReportsRepository {
  /// [reporterId] reports [personId], someone in their group. The person
  /// isn't told. Reporting them again while the first report is open
  /// changes nothing.
  ///
  /// Throws a `MemberActionFailure` when it can't be sent.
  Future<void> reportMember({
    required String reporterId,
    required String personId,
  });
}
