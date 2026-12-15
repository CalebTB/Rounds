import 'package:supabase_flutter/supabase_flutter.dart';

import 'split_offer.dart';
import 'split_offer_rows.dart';
import 'split_repository.dart';

/// Split offers on Supabase: the server functions `my_split_offers` and
/// `close_split_offer` (money-1, Part A). Every error is read by its
/// SQLSTATE alone (`moneyFailureKindForCode`); no answer at all is
/// `offline`.
class SupabaseSplitRepository implements SplitRepository {
  const SupabaseSplitRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<SplitOffer>> offers() => _call(() async {
    final rows = await _client.rpc<List<dynamic>>('my_split_offers');
    return [
      for (final row in rows)
        splitOfferFromRow(Map<String, dynamic>.from(row as Map)),
    ];
  });

  @override
  Future<void> closeOffer(String eventId) => _call(
    () => _client.rpc<void>(
      'close_split_offer',
      params: {'event_id': eventId},
    ),
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on MoneyFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw MoneyFailure(moneyFailureKindForCode(error.code));
    } on FormatException {
      // An answer that can't be read.
      throw const MoneyFailure(MoneyFailureKind.refused);
    } on TypeError {
      throw const MoneyFailure(MoneyFailureKind.refused);
    } on Exception {
      // No answer: no connection, or the request failed on its way.
      throw const MoneyFailure(MoneyFailureKind.offline);
    }
  }
}
