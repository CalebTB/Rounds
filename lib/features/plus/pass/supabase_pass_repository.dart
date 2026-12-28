import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/clock/clock.dart';
import 'group_pass.dart';
import 'paid_group.dart';
import 'pass_failure.dart';
import 'pass_purchase.dart';
import 'pass_repository.dart';
import 'pass_since.dart';

/// Groups' passes on Supabase: the server functions of plus-1, and
/// `group_passes`, whose access rules give a member their own groups'
/// passes and nobody a way to write one.
class SupabasePassRepository implements PassRepository {
  SupabasePassRepository(
    this._client, {
    required Clock clock,
    required String? Function() personId,
  }) : _clock = clock,
       _personId = personId;

  final SupabaseClient _client;
  final Clock _clock;

  /// Who is signed in.
  final String? Function() _personId;

  static const _passes = 'group_passes';

  @override
  Future<GroupPass> pass(String groupId) => _call(() async {
    final (answer, rows) = await (
      _client.rpc<Map<String, dynamic>>(
        'group_plus',
        params: {'group_id': groupId},
      ),
      _client
          .from(_passes)
          .select('created_at, expires_at, grace_until, revoked_at')
          .eq('group_id', groupId),
    ).wait;
    final pass = GroupPass.fromJson(answer);
    return GroupPass.fromJson(
      answer,
      since: passSince(
        state: pass.state,
        until: pass.until,
        passes: [for (final row in rows) _dates(row)],
      ),
    );
  });

  static PassDates _dates(Map<String, dynamic> row) => (
    createdAt: DateTime.parse(row['created_at'] as String),
    expiresAt: DateTime.parse(row['expires_at'] as String),
    graceUntil: switch (row['grace_until']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
    refunded: row['revoked_at'] != null,
  );

  @override
  Future<PassPurchase> startPurchase(String groupId) => _call(() async {
    final answer = await _client.rpc<Map<String, dynamic>>(
      'start_plus_purchase',
      params: {'group_id': groupId},
    );
    return (
      token: answer['token'] as String,
      yearlyId: answer['yearly'] as String,
      monthlyId: answer['monthly'] as String,
    );
  });

  @override
  Future<void> setTestPass(String groupId, PassState state) => _call(
    () => _client.rpc<Map<String, dynamic>>(
      'set_test_plus',
      params: {
        'group_id': groupId,
        'state': state == PassState.none ? 'off' : state.name,
      },
    ),
  );

  @override
  Future<List<PaidGroup>> paidGroups() => _call(() async {
    final me = _personId();
    if (me == null) throw const PassFailure(PassFailureKind.notAMember);
    final now = _clock.now().toUtc().toIso8601String();
    final rows = await _client
        .from(_passes)
        .select('group_id, groups(name)')
        .eq('buyer_id', me)
        .eq('renews', true)
        .isFilter('revoked_at', null)
        .or('expires_at.gt.$now,grace_until.gt.$now')
        .order('created_at', ascending: true);
    // A group can hold a test pass beside a real one: it is named once.
    final byGroup = <String, PaidGroup>{};
    for (final row in rows) {
      final groupId = row['group_id'] as String;
      final group = row['groups'] as Map<String, dynamic>;
      byGroup.putIfAbsent(
        groupId,
        () => (groupId: groupId, name: group['name'] as String),
      );
    }
    return byGroup.values.toList();
  });

  /// Runs a request and turns its error into a [PassFailure]: a refusal by
  /// its code, an answer that can't be read as refused, no answer as
  /// offline.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on ParallelWaitError<Object?, (AsyncError?, AsyncError?)> catch (both) {
      throw _failure((both.errors.$1 ?? both.errors.$2)?.error);
    } on Exception catch (error) {
      throw _failure(error);
    }
  }

  static PassFailure _failure(Object? error) => switch (error) {
    final PassFailure failure => failure,
    PostgrestException(:final code) => PassFailure(
      passFailureKindForCode(code),
    ),
    FormatException() => const PassFailure(PassFailureKind.refused),
    _ => const PassFailure(PassFailureKind.offline),
  };
}
