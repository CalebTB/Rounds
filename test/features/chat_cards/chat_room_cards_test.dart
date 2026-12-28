// The cards an open chat keeps (Chat piece 7, Part A, Builds 2 and 3): read
// with the messages, at most 50 to a call, waiting for the new ones at most
// the quiet wait, and gone once the chat closes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_cards/chat_cards_failure.dart';
import 'package:rounds/features/chat_cards/chat_cards_providers.dart';
import 'package:rounds/features/chat_cards/chat_cards_repository.dart';
import 'package:rounds/features/chat_cards/chat_room_cards.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/photos/data/event_photo_failure.dart';
import 'package:rounds/features/photos/data/photo_reads.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_card_waiting_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_event_photos.dart';
import '../../support/fake_time_zone.dart';
import '../chat/chat_test_kit.dart';

const _room = ChatRoom.group('usuals');

/// The line for the event [id], made in the crew chat.
ChatMessage _made(String id, {ChatMade made = ChatMade.event}) => ChatMessage(
  id: 'line-$id',
  room: _room,
  kind: ChatMessageKind.system,
  body: '',
  clientId: 'line-$id',
  sentAt: noonInCentral.toUtc(),
  line: ChatLineMade(
    actorId: 'jordan',
    actorName: 'Jordan',
    made: made,
    sourceId: null,
    madeId: id,
  ),
);

ChatCardEvent _card(String id, {String hostId = 'jordan', int answered = 1}) =>
    ChatCardEvent(
      eventId: id,
      hostId: hostId,
      title: id,
      state: ChatCardState.open,
      start: const StartsOn(CalendarDay(2026, 12, 19)),
      placeName: null,
      counts: const {},
      faces: const {},
      myAnswer: null,
      answered: answered,
      asked: 4,
    );

/// Answers each read when the test says so, or fails it.
class _Cards implements ChatCardsRepository {
  final reads = <({List<String> ids, Completer<List<ChatCardEvent>> done})>[];

  @override
  Future<List<ChatCardEvent>> cardEvents(List<String> eventIds) {
    final done = Completer<List<ChatCardEvent>>();
    reads.add((ids: eventIds, done: done));
    return done.future;
  }

  @override
  Stream<void> changes(String eventId, {List<String> optionIds = const []}) =>
      const Stream.empty();

  /// Lands the [index]th read, each card with [answered] answers.
  void land(int index, {int answered = 1, String hostId = 'jordan'}) =>
      reads[index].done.complete([
        for (final id in reads[index].ids)
          _card(id, answered: answered, hostId: hostId),
      ]);
}

void main() {
  late _Cards cards;
  late FakeCardWaitingRepository waiting;
  late FakeEventPhotos photos;
  late ProviderContainer container;
  late ProviderSubscription<Map<String, KeptChatCard>> open;

  setUp(() {
    final clock = FakeClock(noonInCentral);
    cards = _Cards();
    photos = FakeEventPhotos();
    waiting = FakeCardWaitingRepository(
      clock,
      held: {
        'mine': const CardWaiting(
          people: [CardWaitingPerson(id: 'riley', name: 'Riley')],
        ),
      },
    );
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuth.signedInAs(sam)),
        clockProvider.overrideWithValue(clock),
        phoneTimeZoneProvider.overrideWithValue(FakeTimeZone.central),
        chatCardsRepositoryProvider.overrideWithValue(cards),
        cardWaitingRepositoryProvider.overrideWithValue(waiting),
        eventPhotosRepositoryProvider.overrideWithValue(photos),
      ],
    );
    addTearDown(container.dispose);
    open = container.listen(chatRoomCardsProvider(_room), (_, _) {});
  });

  ChatRoomCards store() =>
      container.read(chatRoomCardsProvider(_room).notifier);
  Map<String, KeptChatCard> kept() =>
      container.read(chatRoomCardsProvider(_room));

  test('events and date polls have cards; a bring item and a cost don\'t', () {
    expect(
      chatCardIdsIn([
        _made('a'),
        _made('b', made: ChatMade.poll),
        _made('c', made: ChatMade.bring),
        _made('d', made: ChatMade.cost),
        _made('a'),
      ]),
      {'a', 'b'},
    );
  });

  test('a page is read in one call, and more than 50 in two', () async {
    final page = [for (var i = 0; i < 51; i++) _made('e$i')];
    final read = store().readWith(page);
    expect([for (final each in cards.reads) each.ids.length], [50, 1]);
    cards
      ..land(0)
      ..land(1);
    await read;
    expect(kept(), hasLength(51));
  });

  testWidgets('the page waits for its new cards, at most the quiet wait', (
    tester,
  ) async {
    var shown = false;
    unawaited(store().readWith([_made('a')]).then((_) => shown = true));
    await tester.pump(LoadingTiming.quietFor - const Duration(milliseconds: 1));
    expect(shown, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(shown, isTrue);
    expect(kept(), isEmpty, reason: 'it is still being read');

    // The page read again while it is on its way asks nothing more.
    unawaited(store().readWith([_made('a')]));
    expect(cards.reads, hasLength(1));
    cards.land(0);
    await tester.pump();
    expect(kept()['a']?.card?.title, 'a');
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('a card about the event\'s photos waits for their first read, '
      'at most the quiet wait, and asks for no plan\'s card (photos-2)', (
    tester,
  ) async {
    const eventRoom = ChatRoom.event('e1');
    container.listen(chatRoomCardsProvider(eventRoom), (_, _) {});
    final eventCards = container.read(
      chatRoomCardsProvider(eventRoom).notifier,
    );
    final ask = ChatMessage(
      id: 'ask',
      room: eventRoom,
      kind: ChatMessageKind.photos,
      body: '',
      sentAt: noonInCentral.toUtc(),
      card: const ChatPhotoAskCard(night: true),
    );
    photos.hold = Completer<void>();
    var shown = false;
    unawaited(eventCards.readWith([ask]).then((_) => shown = true));
    await tester.pump(LoadingTiming.quietFor - const Duration(milliseconds: 1));
    expect(shown, isFalse);
    photos.hold!.complete();
    await tester.pump();
    await tester.pump();
    expect(shown, isTrue);
    expect(cards.reads, isEmpty);

    // Once read, the page read again waits for nothing.
    shown = false;
    unawaited(eventCards.readWith([ask]).then((_) => shown = true));
    await tester.pump();
    expect(shown, isTrue);
  });

  testWidgets('photos that can\'t be read, or are slow, never keep the chat '
      'from showing (photos-2)', (tester) async {
    for (final slow in [true, false]) {
      final room = ChatRoom.event('slow $slow');
      container.listen(chatRoomCardsProvider(room), (_, _) {});
      photos
        ..hold = slow ? Completer<void>() : null
        ..failure = slow ? null : EventPhotoFailureKind.offline;
      var shown = false;
      unawaited(
        container
            .read(chatRoomCardsProvider(room).notifier)
            .readWith([
              ChatMessage(
                id: 'last call',
                room: room,
                kind: ChatMessageKind.photos,
                body: '',
                sentAt: noonInCentral.toUtc(),
                card: ChatPhotoLastCallCard(clearsAt: DateTime.utc(2026, 12)),
              ),
            ])
            .then((_) => shown = true),
      );
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump();
      expect(shown, isTrue, reason: 'slow: $slow');
    }
    photos.hold = null;
  });

  testWidgets('a card read before is read again behind the page', (
    tester,
  ) async {
    unawaited(store().readWith([_made('a')]));
    cards.land(0);
    await tester.pump();

    var shown = false;
    unawaited(store().readWith([_made('a')]).then((_) => shown = true));
    await tester.pump();
    expect(shown, isTrue);
    expect(cards.reads, hasLength(2));
    cards.land(1, answered: 2);
    await tester.pump();
    expect(kept()['a']?.card?.answered, 2);
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('a failed read shows the line after the quiet wait, and the '
      'next read tries again', (tester) async {
    var shown = false;
    unawaited(store().readWith([_made('a')]).then((_) => shown = true));
    cards.reads.single.done.completeError(const ChatCardsFailure('offline'));
    await tester.pump();
    expect(kept(), isEmpty);
    expect(shown, isFalse);
    await tester.pump(LoadingTiming.quietFor);
    expect(shown, isTrue);
    expect(kept(), {'a': (card: null)});

    unawaited(store().readWith([_made('a')]));
    cards.land(1);
    await tester.pump();
    expect(kept()['a']?.card, isNotNull);
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('the read that started last wins', (tester) async {
    unawaited(store().readWith([_made('a')]));
    unawaited(store().readAgain('a'));
    cards.land(1, answered: 3);
    await tester.pump();
    cards.land(0, answered: 1);
    await tester.pump();
    expect(kept()['a']?.card?.answered, 3);
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('your own answer stands until it has landed, and over any '
      'read that started before', (tester) async {
    unawaited(store().readWith([_made('a')]));
    cards.land(0);
    await tester.pump();
    unawaited(store().readAgain('a'));
    store()
      ..hold('a')
      ..showOwn(_card('a', answered: 2));
    unawaited(store().readAgain('a'));
    cards.land(1);
    await tester.pump();
    expect(kept()['a']?.card?.answered, 2);
    store().letGo('a');
    cards.land(2);
    await tester.pump();
    expect(kept()['a']?.card?.answered, 2);

    unawaited(store().readAgain('a'));
    cards.land(3, answered: 4);
    await tester.pump();
    expect(kept()['a']?.card?.answered, 4);
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('the host\'s row is read with the card and kept with it', (
    tester,
  ) async {
    container.listen(signedInPersonProvider, (_, _) {});
    await tester.pump();
    var shown = false;
    unawaited(store().readWith([_made('mine')]).then((_) => shown = true));
    cards.land(0, hostId: sam.id);
    await tester.pump();
    await tester.pump();
    expect(shown, isTrue);
    expect(waiting.reads, ['mine']);
    final row = container.read(cardWaitingProvider(('mine', 1, 4)));
    expect(row.value?.people, hasLength(1));
    await tester.pump(LoadingTiming.giveUpAfter);
    expect(waiting.reads, ['mine'], reason: 'kept, not read again');
  });

  testWidgets('closing the chat lets them go', (tester) async {
    unawaited(store().readWith([_made('a')]));
    cards.land(0);
    await tester.pump();
    expect(kept(), hasLength(1));
    open.close();
    await tester.pump(const Duration(milliseconds: 1));
    expect(kept(), isEmpty);
    await tester.pump(LoadingTiming.giveUpAfter);
  });

  testWidgets('closing the chat while they are read leaves nothing behind', (
    tester,
  ) async {
    unawaited(store().readWith([_made('a')]));
    open.close();
    await tester.pump();
    cards.land(0);
    await tester.pump(LoadingTiming.giveUpAfter);
    expect(tester.takeException(), isNull);
  });
}
