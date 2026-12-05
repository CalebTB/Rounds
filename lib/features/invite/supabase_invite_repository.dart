import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/timing.dart';
import 'invite_preview.dart';
import 'invite_repository.dart';

/// `invite_preview`, which answers one row for any code, signed in or out.
///
/// The photo columns are left unread: their buckets are for members, so
/// nothing before joining could show them.
class SupabaseInviteRepository implements InviteRepository {
  SupabaseInviteRepository(
    this._client, {
    this.giveUpAfter = LoadingTiming.giveUpAfter,
  });

  final SupabaseClient _client;

  /// How long the server has to answer before it counts as unreachable.
  final Duration giveUpAfter;

  /// `too_many_preview_tries`: this network is over its limit of misses.
  static const _tooManyTries = 'RD046';

  @override
  Future<InvitePreview> preview(String code) async {
    final List<dynamic> rows;
    try {
      rows = await _client
          .rpc<List<dynamic>>('invite_preview', params: {'code': code})
          .timeout(giveUpAfter);
    } on PostgrestException catch (error) {
      throw InviteFailure(
        error.code == _tooManyTries
            ? InviteProblem.tooManyTries
            : InviteProblem.unreachable,
      );
    } on Exception {
      // No connection, no answer in time, or an answer that wasn't rows.
      throw const InviteFailure(InviteProblem.unreachable);
    }
    if (rows.length != 1) throw const InviteFailure(InviteProblem.unreachable);
    return previewOf(rows.single as Map<String, dynamic>);
  }

  /// The one row `invite_preview` answers, read as what the link shows.
  static InvitePreview previewOf(Map<String, dynamic> row) =>
      switch (row['status']) {
        'live' => InviteLive(
          groupId: row['group_id'] as String,
          groupName: row['group_name'] as String,
          inviterName: row['inviter_first_name'] as String,
          memberCount: row['member_count'] as int,
          faces: [
            for (final face in (row['faces'] as List<dynamic>? ?? const []))
              InviteFace(
                firstName:
                    (face as Map<String, dynamic>)['first_name'] as String,
              ),
          ],
          nextEvent: _nextEvent(row),
        ),
        'expired' => InviteExpired(
          inviterName: row['inviter_first_name'] as String?,
        ),
        _ => const InviteUnknown(),
      };

  static InviteNextEvent? _nextEvent(Map<String, dynamic> row) {
    final title = row['next_event_title'] as String?;
    if (title == null) return null;
    final startsAt = row['next_event_starts_at'] as String?;
    final startsOn = row['next_event_starts_on'] as String?;
    return InviteNextEvent(
      title: title,
      startsAt: startsAt == null ? null : DateTime.parse(startsAt).toUtc(),
      startsOn: startsOn == null
          ? null
          : CalendarDay.parse(startsOn).toDateTime(),
      place: row['next_event_place_name'] as String?,
    );
  }
}
