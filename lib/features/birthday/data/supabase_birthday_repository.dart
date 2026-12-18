import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/clock/calendar_day.dart';
import '../birthday_models.dart';
import '../birthday_repository.dart';

/// Birthday plans, their notes and the cards they send (bday-1), through
/// the server functions of `20261218180000_birthday_card.sql`:
///
/// - `seen_birthday_plans`: a friend's plans, as `sees_birthday_plan`
///   allows them (in the group, not the birthday person, open through the
///   7 days after), with the counts, the caller's own note, every note and
///   the stage the plan is at in the birthday person's zone.
/// - `sign_birthday_card`: signs, or changes the caller's note.
/// - `birthday_cards`: the birthday person's sent cards, less notes from
///   anyone they blocked, with whether each one's day is today.
/// - `open_birthday_card`: the first opening.
///
/// What Home shows is read from the stage the server worked out, so the
/// phone's clock never decides it (Builds 7, 16 and 18).
///
/// Every request's error is read by its SQLSTATE alone
/// ([birthdayProblemForCode]).
class SupabaseBirthdayRepository implements BirthdayRepository {
  SupabaseBirthdayRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<BirthdayPlan>> openPlans(String groupId) => _call(
    () async => [
      for (final row in await _seen(groupId: groupId)) _planFrom(row),
    ],
  );

  @override
  Future<BirthdayPlan> plan(String planId) =>
      _call(() async => _planFrom(await _one(planId)));

  @override
  Future<List<BirthdayNote>> notes(String planId) =>
      _call(() async => _notesFrom((await _one(planId))['notes']));

  @override
  Future<void> sign(String planId, String words) => _call(
    () => _client.rpc<void>(
      'sign_birthday_card',
      params: {'target_plan_id': planId, 'words': words},
    ),
  );

  @override
  Future<List<HomeBirthday>> homeBirthdays(String groupId) => _call(() async {
    final (plans, cards) = await (_seen(groupId: groupId), _cards()).wait;
    return [
      for (final card in cards)
        if (card.today && card.card.groupId == groupId) YourCard(card.card),
      for (final row in plans) ?_homeFrom(row),
    ];
  });

  @override
  Future<List<BirthdayCard>> myCards() =>
      _call(() async => [for (final card in await _cards()) card.card]);

  @override
  Future<List<BirthdayCard>> cardsToday() => _call(
    () async => [
      for (final card in await _cards())
        if (card.today) card.card,
    ],
  );

  @override
  Future<void> markOpened(String planId) => _call(
    () => _client.rpc<void>(
      'open_birthday_card',
      params: {'target_plan_id': planId},
    ),
  );

  /// The plans the caller sees, in [groupId] or just [planId], soonest
  /// first.
  Future<List<Map<String, dynamic>>> _seen({
    String? groupId,
    String? planId,
  }) async {
    final rows = await _client.rpc<List<dynamic>>(
      'seen_birthday_plans',
      params: {'target_group_id': groupId, 'target_plan_id': planId},
    );
    return rows.cast<Map<String, dynamic>>();
  }

  /// One plan the caller sees, or notFound.
  Future<Map<String, dynamic>> _one(String planId) async {
    final rows = await _seen(planId: planId);
    if (rows.isEmpty) throw const BirthdayFailure(BirthdayProblem.notFound);
    return rows.first;
  }

  /// The caller's sent cards, newest first, each with whether its day is
  /// today in the birthday person's zone.
  Future<List<({BirthdayCard card, bool today})>> _cards() async {
    final rows = await _client.rpc<List<dynamic>>('birthday_cards');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        (card: _cardFrom(row), today: row['today'] as bool),
    ];
  }

  /// What Home shows for one of a friend's plans, by the server's stage:
  /// the heads-up while it is open, the last call the day before for
  /// someone who hasn't signed (the heads-up for someone who has), the
  /// day's card on the day, and nothing in the 7 days after.
  static HomeBirthday? _homeFrom(Map<String, dynamic> row) {
    final plan = _planFrom(row);
    return switch (row['stage']) {
      'open' => HeadsUp(plan),
      'last_call' when plan.youSigned => HeadsUp(plan),
      'last_call' => LastCall(
        plan,
        signers: [
          for (final note in _notesFrom(row['notes']))
            (id: note.authorId, name: note.authorName),
        ],
      ),
      'today' => FriendToday(plan),
      _ => null,
    };
  }

  static BirthdayPlan _planFrom(Map<String, dynamic> row) => BirthdayPlan(
    id: row['id'] as String,
    groupId: row['group_id'] as String,
    personId: row['person_id'] as String,
    personName: row['person_name'] as String,
    birthday: CalendarDay.parse(row['birthday'] as String),
    opensAt: DateTime.parse(row['opens_at'] as String),
    sendsAt: DateTime.parse(row['sends_at'] as String),
    closesAt: DateTime.parse(row['closes_at'] as String),
    sentAt: _when(row['sent_at']),
    openedAt: _when(row['opened_at']),
    signedCount: row['signed_count'] as int,
    groupSize: row['group_size'] as int,
    youSigned: row['you_signed'] as bool,
    yourNote: row['your_note'] as String?,
  );

  static BirthdayCard _cardFrom(Map<String, dynamic> row) => BirthdayCard(
    planId: row['plan_id'] as String,
    groupId: row['group_id'] as String,
    groupName: row['group_name'] as String,
    groupPhotoPath: row['group_photo_path'] as String?,
    birthday: CalendarDay.parse(row['birthday'] as String),
    notes: _notesFrom(row['notes']),
    openedAt: _when(row['opened_at']),
  );

  /// The notes in a row's `notes`, oldest first, as the server ordered
  /// them.
  static List<BirthdayNote> _notesFrom(Object? notes) => [
    for (final note
        in (notes as List<dynamic>? ?? const []).cast<Map<String, dynamic>>())
      BirthdayNote(
        authorId: note['author_id'] as String,
        authorName: note['author_name'] as String,
        words: note['words'] as String,
        writtenAt: DateTime.parse(note['written_at'] as String),
      ),
  ];

  static DateTime? _when(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  /// Runs a request, and turns its error into a [BirthdayFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on BirthdayFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw BirthdayFailure(birthdayProblemForCode(error.code));
    } on Exception {
      throw const BirthdayFailure(BirthdayProblem.unreachable);
    } on TypeError {
      throw const BirthdayFailure(BirthdayProblem.unreachable);
    }
  }
}
