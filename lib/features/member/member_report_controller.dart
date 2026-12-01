import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import 'blocks_repository.dart';
import 'member_block_controller.dart';
import 'member_providers.dart';

/// How a report ended.
enum ReportOutcome {
  /// It reached the team.
  sent,

  /// It didn't: no connection, the server refused, or it ran past
  /// `LoadingTiming.giveUpAfter`.
  failed,

  /// Nothing was sent: one was already on its way.
  skipped,
}

/// Reporting one person, by the reporter and theirs: true while it sends.
final memberReportProvider = NotifierProvider.autoDispose
    .family<MemberReportController, bool, MemberPair>(
      MemberReportController.new,
    );

/// Reports [pair]'s person to the team for the signed-in person
/// (`ReportsRepository`). The person isn't told. A second report while one
/// is sending sends nothing.
class MemberReportController extends Notifier<bool> {
  MemberReportController(this.pair);

  final MemberPair pair;

  @override
  bool build() => false;

  Future<ReportOutcome> report() async {
    if (state) return ReportOutcome.skipped;
    final reports = ref.read(reportsRepositoryProvider);
    // The send and what follows it finish, even if the profile goes.
    final stay = ref.keepAlive();
    state = true;
    try {
      await reports
          .reportMember(reporterId: pair.blockerId, personId: pair.personId)
          .timeout(LoadingTiming.giveUpAfter);
      return ReportOutcome.sent;
    } on MemberActionFailure {
      return ReportOutcome.failed;
    } on TimeoutException {
      return ReportOutcome.failed;
    } finally {
      state = false;
      stay.close();
    }
  }
}
