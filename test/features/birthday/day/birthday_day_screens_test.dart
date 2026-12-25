import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/day/birthday_envelope_watch.dart';
import 'package:rounds/features/birthday/day/birthday_envelopes.dart';
import 'package:rounds/features/birthday/day/birthday_today_mark.dart';
import 'package:rounds/features/birthday/day/envelope_memory.dart';
import 'package:rounds/features/birthday/home/home_your_card_card.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_line_words.dart';
import 'package:rounds/features/you/you_birthday_cards.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_birthday_repository.dart';
import 'day_kit.dart';

/// Where the card waits (bday-1, Part E): Home on your birthday (Builds
/// 16, V2BdayHomeDay), your Birthday cards (Builds 19, V2BdayYouCards;
/// Done when 12) and the crew chat's line on the day (Builds 17,
/// V2BdayCrewChatDay).
void main() {
  final strings = lookupAppLocalizations(const Locale('en'));

  group('Home on your birthday', () {
    testWidgets('says who the card is from, how many wrote, and opens it '
        'from the window', (tester) async {
      final opener = FakeCardOpener();
      await pumpDay(
        tester,
        HomeYourCardCard(birthday: YourCard(priyaCard())),
        opener: opener,
      );
      expect(find.text('TODAY · YOUR BIRTHDAY'), findsOneWidget);
      expect(find.text('A card from The Usuals'), findsOneWidget);
      expect(find.text('7 messages'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('^7 friends signed it')),
        findsOneWidget,
      );
      expect(find.byType(AppAvatar), findsNWidgets(4));

      await tester.tap(find.text('Open your card'));
      await tester.pumpAndSettle();
      expect(opener.opens.single.planId, BdayPeople.priyaPlan);
      expect(opener.opens.single.fromWindow, isTrue);
    });

    testWidgets('one note reads as one message', (tester) async {
      final card = BirthdayCard(
        planId: BdayPeople.priyaPlan,
        groupId: BdayPeople.theUsuals,
        groupName: 'The Usuals',
        birthday: priyaBirthday,
        notes: priyaCardNotes.take(1).toList(),
      );
      await pumpDay(tester, HomeYourCardCard(birthday: YourCard(card)));
      expect(find.text('1 message'), findsOneWidget);
      expect(find.byType(AppAvatar), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('holds at the largest text size on a small phone, '
          '${brightness.name}', (tester) async {
        await pumpDay(
          tester,
          HomeYourCardCard(birthday: YourCard(priyaCard())),
          brightness: brightness,
          width: 320,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('your Birthday cards', () {
    FakeBirthdayRepository withCards(List<BirthdayCard> cards) {
      final fake = FakeBirthdayRepository(caller: () => BdayPeople.priya);
      fake.cards[BdayPeople.priya] = cards;
      return fake;
    }

    testWidgets('lists every card, newest first, and opens one from the '
        'window', (tester) async {
      final opener = FakeCardOpener();
      await pumpDay(
        tester,
        const YouBirthdayCards(),
        birthdays: withCards([priyaCard(), climbingCard]),
        opener: opener,
      );
      expect(find.text('BIRTHDAY CARDS'), findsOneWidget);
      expect(find.text('The Usuals'), findsOneWidget);
      expect(find.text('Dec 15, 2026 · 7 messages'), findsOneWidget);
      expect(find.text('Climbing crew'), findsOneWidget);
      expect(find.text('Dec 15, 2026 · 4 messages'), findsOneWidget);
      expect(find.text('Only you see your cards.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('The Usuals')).dy,
        lessThan(tester.getTopLeft(find.text('Climbing crew')).dy),
      );

      await tester.tap(find.text('Climbing crew'));
      await tester.pumpAndSettle();
      expect(opener.opens.single.planId, climbingCard.planId);
      expect(opener.opens.single.fromWindow, isTrue);
    });

    testWidgets('takes no room with no cards, as for a friend', (tester) async {
      await pumpDay(
        tester,
        const YouBirthdayCards(padding: EdgeInsets.all(24)),
        birthdays: withCards(const []),
      );
      expect(find.text('BIRTHDAY CARDS'), findsNothing);
      expect(
        tester
            .getSize(find.byType(YouBirthdayCards, skipOffstage: false))
            .height,
        0,
        reason: 'not even its padding',
      );
    });

    for (final brightness in Brightness.values) {
      testWidgets('holds at the largest text size on a small phone, '
          '${brightness.name}', (tester) async {
        await pumpDay(
          tester,
          const YouBirthdayCards(),
          birthdays: withCards([priyaCard(), climbingCard]),
          brightness: brightness,
          width: 320,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the crew chat’s line', () {
    test('reads the server’s line, and leaves out one with no name', () {
      final line = ChatLine.fromData({
        'line': 'birthday_today',
        'plan_id': BdayPeople.priyaPlan,
        'person_id': BdayPeople.priya,
        'person_name': 'Priya',
      });
      expect(
        line,
        const ChatLineBirthdayToday(
          personId: BdayPeople.priya,
          personName: 'Priya',
        ),
      );
      expect(line!.actorId, isNull, reason: 'nobody made it: new to all');
      expect(ChatLine.fromData(line.toData()), line);
      expect(
        ChatLine.fromData({'line': 'birthday_today', 'person_name': ' '}),
        isNull,
      );
    });

    test('says whose birthday it is, the same for the birthday person', () {
      const line = ChatLineBirthdayToday(
        personId: BdayPeople.priya,
        personName: 'Priya',
      );
      for (final viewer in [BdayPeople.priya, BdayPeople.caleb]) {
        expect(
          strings.chatLineText(
            line,
            const SystemTimeZone(),
            viewerId: viewer,
            twentyFourHour: false,
          ),
          'Priya’s birthday is today',
        );
      }
    });

    testWidgets('is a sunny line, heard as one note', (tester) async {
      await pumpDay(tester, const BirthdayTodayMark(name: 'Priya'));
      expect(
        find.bySemanticsLabel('Priya’s birthday is today'),
        findsOneWidget,
      );
      final words = tester.widget<Text>(
        find.descendant(
          of: find.byType(BirthdayTodayMark),
          matching: find.byType(Text),
        ),
      );
      final spans = (words.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((s) => s.text), ['', 'Priya’s birthday', ' is today']);
    });

    for (final brightness in Brightness.values) {
      testWidgets('wraps rather than be cut at the largest text size on a '
          'small phone, ${brightness.name}', (tester) async {
        await pumpDay(
          tester,
          const BirthdayTodayMark(name: 'Bartholomew-Alexander'),
          brightness: brightness,
          width: 320,
          textScale: largestTextScale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the watch', () {
    late Ringer routes;
    late Ringer broughtBack;
    late FakeCardOpener opener;
    late BuildContext context;
    late bool bare;

    BirthdayEnvelopeWatch watch() {
      final birthdays = FakeBirthdayRepository.priya(
        caller: () => BdayPeople.priya,
      );
      final it = BirthdayEnvelopeWatch(
        envelopes: BirthdayEnvelopes(
          personId: BdayPeople.priya,
          repository: birthdays,
          memory: MemoryEnvelopeMemory(),
          opener: opener,
        ),
        routes: routes,
        broughtBack: broughtBack,
        homeBare: () => bare,
        over: () => context,
      );
      addTearDown(it.dispose);
      return it;
    }

    setUp(() {
      routes = Ringer();
      broughtBack = Ringer();
      opener = FakeCardOpener();
      bare = true;
    });

    Future<void> pumpHome(WidgetTester tester) => tester.pumpWidget(
      Builder(
        builder: (built) {
          context = built;
          return const SizedBox();
        },
      ),
    );

    testWidgets('with the gate in this open, Home’s card owes nothing: the '
        'gate decides', (tester) async {
      await pumpHome(tester);
      final it = watch()..gated();
      it.homeCardShown();
      await tester.pumpAndSettle();
      expect(it.owed, isFalse);
      expect(opener.opens, isEmpty);
    });

    testWidgets('without it, Home’s card showing is a landing on Home', (
      tester,
    ) async {
      await pumpHome(tester);
      watch().homeCardShown();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(opener.opens.single.planId, BdayPeople.priyaPlan);
    });

    testWidgets('a push or a link owes it until Home is bare', (tester) async {
      await pumpHome(tester);
      bare = false;
      final it = watch();
      broughtBack.ring();
      await tester.pump();
      expect(it.owed, isTrue);
      expect(opener.opens, isEmpty);

      bare = true;
      routes.ring();
      await tester.pumpAndSettle();
      expect(it.owed, isFalse);
      expect(opener.opens, hasLength(1));
    });

    testWidgets('a plain open owes nothing', (tester) async {
      await pumpHome(tester);
      final it = watch();
      routes.ring();
      await tester.pumpAndSettle();
      expect(it.owed, isFalse);
      expect(opener.opens, isEmpty);
    });
  });
}
