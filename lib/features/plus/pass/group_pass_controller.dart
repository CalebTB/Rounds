import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/group_limits_controller.dart' show GroupOfPerson;
import 'group_pass.dart';
import 'pass_providers.dart';

/// One group's pass as the server last gave it to one person
/// (`groupPassOfProvider`, behind `groupPassProvider`), kept as
/// `GroupLimitsController` keeps the group's limits.
///
/// It is read once when first asked. [readAgain] asks again quietly: what
/// shows stays while it does, and stays when the read fails, so a row
/// never flickers or empties because the phone went offline.
class GroupPassController extends AsyncNotifier<GroupPass> {
  GroupPassController(this.asked);

  /// Whose answer this is, and about which group.
  final GroupOfPerson asked;

  /// Whether a read started by [readAgain] runs, and whether another was
  /// asked for meanwhile: one more follows it, however many asked.
  bool _reading = false;
  bool _again = false;

  @override
  Future<GroupPass> build() => _read();

  /// Asks the server again, quietly. A read already on its way is followed
  /// by one more, so what lands is never older than the call.
  Future<void> readAgain() async {
    if (_reading) {
      _again = true;
      return;
    }
    _reading = true;
    try {
      do {
        _again = false;
        await _readQuietly();
      } while (_again && ref.mounted);
    } finally {
      _reading = false;
    }
  }

  Future<void> _readQuietly() async {
    try {
      final pass = await _read();
      if (ref.mounted) state = AsyncData(pass);
    } on Exception catch (error, stack) {
      if (ref.mounted && !state.hasValue) state = AsyncError(error, stack);
    }
  }

  Future<GroupPass> _read() =>
      ref.read(passRepositoryProvider).pass(asked.groupId);
}
