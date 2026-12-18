import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../money/pay_links.dart';
import 'chip_in_repository.dart';

/// A birthday plan's gift chip-in (bday-3), through the server functions
/// of `20261218200000_birthday_chip_in.sql`:
///
/// - `plan_chip_in`: the plan's chip-in as a friend in the plan sees it,
///   with the organiser's name and pay links, every share with its
///   person's name, and the caller's own amount.
/// - `start_chip_in`, `change_chip_in`, `cancel_chip_in`: the organiser's.
/// - `chip_in`, `undo_chip_in`: marking your own amount paid, or taking it
///   back.
///
/// Every request's error is read by its SQLSTATE alone
/// ([chipInProblemForCode]).
class SupabaseChipInRepository implements ChipInRepository {
  SupabaseChipInRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<ChipIn?> forPlan(String planId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'plan_chip_in',
      params: {'target_plan_id': planId},
    );
    final row = rows.cast<Map<String, dynamic>>().firstOrNull;
    return row == null ? null : _chipInFrom(row);
  });

  @override
  Future<void> start(
    String planId, {
    required String gift,
    String? link,
    required int targetCents,
  }) => _call(
    () => _client.rpc<void>(
      'start_chip_in',
      params: {
        'target_plan_id': planId,
        'gift': gift,
        'link': link,
        'target_cents': targetCents,
      },
    ),
  );

  @override
  Future<void> chipIn(String chipInId, int amountCents) => _call(
    () => _client.rpc<void>(
      'chip_in',
      params: {'target_chip_in_id': chipInId, 'amount_cents': amountCents},
    ),
  );

  @override
  Future<void> undo(String chipInId) => _call(
    () => _client.rpc<void>(
      'undo_chip_in',
      params: {'target_chip_in_id': chipInId},
    ),
  );

  @override
  Future<void> change(
    String chipInId, {
    required String gift,
    String? link,
    required int targetCents,
  }) => _call(
    () => _client.rpc<void>(
      'change_chip_in',
      params: {
        'target_chip_in_id': chipInId,
        'gift': gift,
        'link': link,
        'target_cents': targetCents,
      },
    ),
  );

  @override
  Future<void> cancel(String chipInId) => _call(
    () => _client.rpc<void>(
      'cancel_chip_in',
      params: {'target_chip_in_id': chipInId},
    ),
  );

  static ChipIn _chipInFrom(Map<String, dynamic> row) => ChipIn(
    id: row['id'] as String,
    planId: row['plan_id'] as String,
    organiserId: row['organiser_id'] as String,
    organiserName: row['organiser_name'] as String,
    gift: row['gift'] as String,
    link: row['link'] as String?,
    targetCents: row['target_cents'] as int,
    payLinks: PayLinks(
      venmo: row['venmo'] as String?,
      cashApp: row['cashapp'] as String?,
      zelle: row['zelle'] as String?,
    ),
    youOrganise: row['you_organise'] as bool,
    yourCents: row['your_cents'] as int?,
    shares: [
      for (final share
          in (row['shares'] as List<dynamic>? ?? const [])
              .cast<Map<String, dynamic>>())
        ChipInShare(
          personId: share['person_id'] as String,
          name: share['name'] as String,
          amountCents: share['amount_cents'] as int,
          paidAt: DateTime.parse(share['paid_at'] as String),
        ),
    ],
  );

  /// Runs a request, and turns its error into a [ChipInFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ChipInFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw ChipInFailure(chipInProblemForCode(error.code));
    } on Exception {
      throw const ChipInFailure(ChipInProblem.unreachable);
    } on TypeError {
      throw const ChipInFailure(ChipInProblem.unreachable);
    }
  }
}
