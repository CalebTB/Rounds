// Chat piece 6, Part A · which chips a message offers (Builds 1, 2, 4 and
// 5), and what becomes of them, without a screen: the four kinds, at most
// two in the message's order, the crew chat's limits, forms not yet built,
// and using, Not now and a newer message.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/plan_action.dart';
import 'package:rounds/features/chat_plan/plan_reader.dart';
import 'package:rounds/features/chat_suggest/suggest_actions.dart';
import 'package:rounds/features/chat_suggest/suggest_offer.dart';

import '../chat/chat_test_kit.dart';

const _event = ChatRoom.event('friendsgiving');
const _crew = ChatRoom.group('usuals');

List<PlanAction> _offers(
  String text, {
  ChatRoom room = _event,
  bool bringListOn = true,
  Set<PlanAction>? ready,
}) => suggestedActions(
  text: text,
  reading: PlanReader.read(text, noonInCentral, zone),
  room: room,
  bringListOn: bringListOn,
  ready: (action) => ready?.contains(action) ?? true,
  now: noonInCentral,
  zone: zone,
);

void main() {
  group('which chips a message offers', () {
    test('the four kinds on V2ChatSuggest', () {
      expect(_offers('I’ll bring chips'), [PlanAction.bring]);
      expect(_offers('I paid \$40 for ice and drinks'), [PlanAction.split]);
      expect(_offers('Game night, Fri or Sat?', room: _crew), [
        PlanAction.poll,
      ]);
      expect(_offers('Leftovers lunch Sunday at 1?', room: _crew), [
        PlanAction.event,
      ]);
    });

    test('two, in the order the message says them', () {
      expect(_offers('Grabbed ice and drinks, \$40. I’ll bring chips too'), [
        PlanAction.split,
        PlanAction.bring,
      ]);
      expect(_offers('I’ll bring chips too. Grabbed ice and drinks, \$40'), [
        PlanAction.bring,
        PlanAction.split,
      ]);
      expect(_offers('I’ll bring pie Friday, paid \$12 for it'), [
        PlanAction.bring,
        PlanAction.split,
      ]);
    });

    test('never more than two', () {
      final offers = _offers('I’ll bring chips, paid \$12, dinner Friday?');
      expect(offers, hasLength(mostSuggestions));
      expect(offers, [PlanAction.bring, PlanAction.split]);
    });

    test('nothing for a message with no plan in it', () {
      expect(_offers('Running ten minutes late'), isEmpty);
      expect(_offers('Let’s grab dinner'), isEmpty);
    });

    test('the crew chat never offers Add to bring list or Split it', () {
      const both = 'Grabbed ice and drinks, \$40. I’ll bring chips too';
      expect(_offers(both, room: _crew), isEmpty);
      expect(_offers('Dinner Friday? I’ll bring chips, \$20', room: _crew), [
        PlanAction.event,
      ]);
      expect(_offers('Game night, Fri or Sat?', room: _crew), [
        PlanAction.poll,
      ]);
    });

    test('an event’s chat never starts a new plan (Caleb, Dec 15)', () {
      expect(_offers('Game night, Fri or Sat?'), isEmpty);
      expect(_offers('Leftovers lunch Sunday at 1?'), isEmpty);
      expect(_offers('I’ll bring pie Friday'), [PlanAction.bring]);
    });

    test('no Add to bring list while the bring list is off', () {
      expect(_offers('I’ll bring chips', bringListOn: false), isEmpty);
    });

    test('only actions whose form is built', () {
      expect(
        _offers(
          'Grabbed ice and drinks, \$40. I’ll bring chips too',
          ready: {PlanAction.bring},
        ),
        [PlanAction.bring],
      );
      expect(
        _offers('Game night, Fri or Sat?', room: _crew, ready: {}),
        isEmpty,
      );
    });
  });

  group('what becomes of them', () {
    final reading = PlanReader.read('x', noonInCentral, zone);
    SuggestOffer offering() => const SuggestOffer.watching(
      sentHere: true,
    ).read(reading, [PlanAction.split, PlanAction.bring]);

    test('a message not seen waiting here is never read', () {
      const offer = SuggestOffer.watching(sentHere: false);
      expect(offer.waitsToRead, isFalse);
      expect(offer.sawWaiting().waitsToRead, isTrue);
    });

    test('it is read once', () {
      expect(offering().waitsToRead, isFalse);
      expect(offering().shows, isTrue);
    });

    test('using one leaves the other', () {
      final offer = offering().used(PlanAction.bring);
      expect(offer.lastShown, [PlanAction.split]);
      expect(offer.shows, isTrue);
      expect(offer.used(PlanAction.split).shows, isFalse);
    });

    test('Not now, or a newer message, clears both for good', () {
      final offer = offering().cleared();
      expect(offer.shows, isFalse);
      expect(offer.sawWaiting().shows, isFalse);
      expect(offer.waitsToRead, isFalse);
      // A message cleared before it was read is never read.
      expect(
        const SuggestOffer.watching(sentHere: true).cleared().waitsToRead,
        isFalse,
      );
    });
  });
}
