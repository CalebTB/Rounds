import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/santa_answer.dart';
import '../models/santa_detail.dart';
import '../models/santa_match.dart';
import '../models/santa_pair.dart';
import '../models/wish_list.dart';
import '../models/wish_text.dart';
import 'santa_failure.dart';
import 'santa_repository.dart';

/// Secret Santa in `secret_santa`, `ss_participants`, `ss_exclusions`,
/// `ss_assignments` and `ss_wishes`, with the group's members from
/// `memberships` and a match's first name from `profiles`; and the server
/// functions `set_secret_santa_budget`, `add_ss_exclusion`,
/// `remove_ss_exclusion` and `draw_secret_santa`.
///
/// The event is read with its Secret Santa row and the four tables
/// embedded, in one request, and the access rules decide what comes back:
/// the pairs only for the host, only the caller's own match, and only their
/// own and their match's wish lists. Every read names its columns.
///
/// Every request's error is read by its SQLSTATE alone
/// (`santaProblemForCode`). Nothing reads with `.maybeSingle()`, which
/// loses the SQLSTATE (see `SupabaseEventsRepository`): a single row is
/// read as a list of at most one.
class SupabaseSantaRepository implements SantaRepository {
  SupabaseSantaRepository(this._client);

  final SupabaseClient _client;

  static const _events = 'events';
  static const _memberships = 'memberships';
  static const _profiles = 'profiles';
  static const _participants = 'ss_participants';
  static const _wishes = 'ss_wishes';

  static const _eventColumns =
      'id, group_id, creator_id, '
      'secret_santa(budget_cents, drawn_at, '
      'ss_participants(user_id, joined, answered_at), '
      'ss_exclusions(a, b), '
      'ss_assignments(giver, receiver), '
      'ss_wishes(user_id, note, links))';

  @override
  Future<SantaDetail> load(String eventId, {required String personId}) =>
      _call(() async {
        final rows = await _client
            .from(_events)
            .select(_eventColumns)
            .eq('id', eventId)
            .limit(1);
        if (rows.isEmpty) throw const SantaFailure(SantaProblem.notFound);
        final event = rows.single;
        final santa = _oneRow(event['secret_santa']);
        if (santa == null) throw const SantaFailure(SantaProblem.off);

        // A one-off has no group: its people with accounts (Sprint 17).
        final groupId = event['group_id'] as String?;
        final receiverId = _receiverOf(santa, personId);
        final (members, groupName) = await (
          groupId == null ? _eventAccounts(eventId) : _activeMembers(groupId),
          receiverId == null || groupId == null
              ? Future<String?>.value()
              : _firstName(receiverId),
        ).wait;
        final receiverName = groupId == null && receiverId != null
            ? (_accountNames[eventId] ?? const {})[receiverId]
            : groupName;
        final wishes = _wishesByPerson(santa);
        return SantaDetail(
          eventId: eventId,
          groupId: groupId,
          hostId: event['creator_id'] as String,
          personId: personId,
          members: members,
          answers: _answers(santa, members.toSet()),
          budgetCents: (santa['budget_cents'] as num?)?.toInt(),
          drawnAt: _moment(santa['drawn_at']),
          pairs: [
            for (final pair in santa['ss_exclusions'] as List<dynamic>)
              SantaPair(pair['a'] as String, pair['b'] as String),
          ],
          myWish: wishes[personId] ?? WishList.empty,
          match: receiverId == null
              ? null
              : SantaMatch(
                  receiverId: receiverId,
                  name: receiverName,
                  wish: wishes[receiverId] ?? WishList.empty,
                ),
        );
      });

  /// One row per person and event: a first answer inserts it, a changed
  /// one updates it. The server sets `answered_at`.
  @override
  Future<void> answer(
    String eventId, {
    required String personId,
    required SantaAnswer answer,
  }) => _call(() async {
    await _client.from(_participants).upsert({
      'event_id': eventId,
      'user_id': personId,
      'joined': answer.joinedOnWire,
    }, onConflict: 'event_id,user_id');
  });

  /// One list per person and event, replaced whole. A link with no name is
  /// sent without one.
  @override
  Future<void> saveWish(
    String eventId, {
    required String personId,
    required WishList wish,
  }) => _call(() async {
    await _client.from(_wishes).upsert({
      'event_id': eventId,
      'user_id': personId,
      'note': tidyNote(wish.note ?? ''),
      'links': [
        for (final link in wish.links)
          {'url': link.url, 'name': ?tidyLinkName(link.name)},
      ],
    }, onConflict: 'event_id,user_id');
  });

  @override
  Future<void> setGiftLimit(String eventId, {required int? dollars}) => _call(
    () => _client.rpc<void>(
      'set_secret_santa_budget',
      params: {
        'target_event_id': eventId,
        'new_budget_cents': dollars == null ? null : dollars * 100,
      },
    ),
  );

  @override
  Future<void> addPair(String eventId, SantaPair pair) =>
      _pair('add_ss_exclusion', eventId, pair);

  @override
  Future<void> removePair(String eventId, SantaPair pair) =>
      _pair('remove_ss_exclusion', eventId, pair);

  @override
  Future<void> draw(String eventId) => _call(
    () => _client.rpc<void>(
      'draw_secret_santa',
      params: {'target_event_id': eventId},
    ),
  );

  Future<void> _pair(String function, String eventId, SantaPair pair) => _call(
    () => _client.rpc<void>(
      function,
      params: {
        'target_event_id': eventId,
        'person_a': pair.a,
        'person_b': pair.b,
      },
    ),
  );

  /// A one-off's people with accounts, its host first (`event_people`):
  /// web guests aren't in a draw (Sprint 17 contract).
  ///
  /// Their names are kept by event ([_accountNames]), so a match's name
  /// comes from the people on the one-off, not from a group.
  Future<List<String>> _eventAccounts(String eventId) async {
    final rows = await _client.rpc<List<dynamic>>(
      'event_people',
      params: {'event_id': eventId},
    );
    final names = <String, String>{
      for (final row in rows)
        if ((row as Map)['user_id'] case final String id)
          id: row['display_name'] as String? ?? '',
    };
    _accountNames[eventId] = names;
    return names.keys.toList();
  }

  /// A one-off's people with accounts' names, by event, then by person.
  final _accountNames = <String, Map<String, String>>{};

  /// The group's active members' ids, in the order they joined.
  Future<List<String>> _activeMembers(String groupId) async {
    final rows = await _client
        .from(_memberships)
        .select('user_id')
        .eq('group_id', groupId)
        .isFilter('left_at', null)
        .order('joined_at', ascending: true)
        .order('user_id', ascending: true);
    return [for (final row in rows) row['user_id'] as String];
  }

  /// [personId]'s first name, or null when their profile can't be read:
  /// they left the group.
  Future<String?> _firstName(String personId) async {
    final rows = await _client
        .from(_profiles)
        .select('display_name')
        .eq('id', personId)
        .limit(1);
    return rows.isEmpty ? null : rows.single['display_name'] as String;
  }

  /// Whom [personId] gives to, from the one row of `ss_assignments` they
  /// can read, or null before the draw or when they aren't in it.
  static String? _receiverOf(Map<String, dynamic> santa, String personId) {
    for (final row in santa['ss_assignments'] as List<dynamic>) {
      if (row['giver'] == personId) return row['receiver'] as String;
    }
    return null;
  }

  /// The active members' answers, earliest first; two at the same moment
  /// by the person's id.
  static Map<String, SantaAnswer> _answers(
    Map<String, dynamic> santa,
    Set<String> members,
  ) {
    final rows = [
      for (final row in santa['ss_participants'] as List<dynamic>)
        if (members.contains(row['user_id'])) row as Map<String, dynamic>,
    ]..sort(_byWhenAnswered);
    return {
      for (final row in rows)
        row['user_id'] as String: SantaAnswer.fromWire(row['joined'] as bool),
    };
  }

  static int _byWhenAnswered(Map<String, dynamic> a, Map<String, dynamic> b) {
    final byTime = DateTime.parse(
      a['answered_at'] as String,
    ).compareTo(DateTime.parse(b['answered_at'] as String));
    return byTime != 0
        ? byTime
        : (a['user_id'] as String).compareTo(b['user_id'] as String);
  }

  static Map<String, WishList> _wishesByPerson(Map<String, dynamic> santa) => {
    for (final row in santa['ss_wishes'] as List<dynamic>)
      row['user_id'] as String: WishList(
        note: row['note'] as String?,
        links: [
          for (final link in row['links'] as List<dynamic>)
            WishLink(url: link['url'] as String, name: link['name'] as String?),
        ],
      ),
  };

  static DateTime? _moment(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  /// PostgREST embeds a one-to-one row as an object, or null when there is
  /// none; as a list if it can't tell the link is one-to-one.
  static Map<String, dynamic>? _oneRow(Object? embedded) => switch (embedded) {
    Map<String, dynamic>() => embedded,
    List(isNotEmpty: true, :final first) => first as Map<String, dynamic>,
    _ => null,
  };

  /// Runs a request, and turns its error into a [SantaFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on SantaFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw SantaFailure(santaProblemForCode(error.code));
    } on Exception {
      throw const SantaFailure(SantaProblem.unreachable);
    }
  }
}
