// The thank-you the Buy screen turns into (V2PlusThanks; plus-1 Part B):
// who it is on for, their faces, good first things that lead somewhere,
// and the way back.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/config/plus_buy_open.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/group_theme/group_theme_screen.dart';
import 'package:rounds/features/plus/buy/buy_header.dart';
import 'package:rounds/features/plus/buy/buy_outcome.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/buy/thanks_faces.dart';
import 'package:rounds/features/plus/buy/thanks_view.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';
import 'package:rounds/features/plus/store/stand_in_plus_store.dart';

import '../../../core/widgets/harness.dart' show pumpComponent;
import '../../../support/app_harness.dart';
import '../../../support/fake_group_limits_repository.dart';
import '../../events/events_support.dart';
import '../manage/plus_row_kit.dart' show alex;
import 'buy_test_kit.dart';

void main() {
  /// Sam has bought it, in a group with one event behind it unless said.
  Future<BuyWorld> thanked(
    WidgetTester tester, {
    bool past = true,
    bool swapsIcon = true,
    TestPerson? me,
  }) async {
    final world = BuyWorld(me: me)..swapsIcon = swapsIcon;
    if (past) {
      world.world.add(
        'Bonfire night',
        central(const CalendarDay(2026, 11, 14), 19),
      );
    }
    await world.open(tester);
    await pay(tester);
    world.turnOn(buyer: me);
    world.store.say(PlusStoreEvent.turnedOn);
    await tester.pumpAndSettle();
    return world;
  }

  testWidgets('it is on for everyone, and says where the group sees who '
      'pays', (tester) async {
    await thanked(tester);
    expect(
      find.text('This round’s\non you', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Rounds+ is on for all 7 of The Usuals.'), findsOne);
    expect(
      find.text('In Group settings, everyone sees “Rounds+ is on Sam”.'),
      findsOne,
    );
    expect(
      find.descendant(
        of: find.byType(ThanksFaces),
        matching: find.byType(AppAvatar),
      ),
      findsNWidgets(7),
    );
    // Nothing of the offer is left behind it.
    expect(find.text(strings.plusBuyRestore), findsNothing);
    expect(find.textContaining(r'$'), findsNothing);
  });

  for (final (name, way) in [
    ('Done', find.widgetWithText(AppButton, strings.plusBuyDone)),
    ('Close', find.byType(BuyClose)),
  ]) {
    testWidgets('$name closes it as bought', (tester) async {
      final world = await thanked(tester);
      await tester.ensureVisible(way);
      await tester.pumpAndSettle();
      await tester.tap(way);
      await tester.pumpAndSettle();
      expect(find.byType(BuyScreen), findsNothing);
      expect(world.outcome, BuyOutcome.bought);
    });
  }

  testWidgets('the photos row opens the last event’s photos', (tester) async {
    final world = await thanked(tester);
    expect(find.text('Bonfire night was your last one.'), findsOne);
    await tester.tap(find.text(strings.plusBuyFirstPhotos));
    await tester.pumpAndSettle();
    expect(world.outcome, BuyOutcome.bought);
    expect(find.byType(BuyScreen), findsNothing);
    expect(find.byType(EventScreen), findsOne);
    expect(find.textContaining('Bonfire night'), findsWidgets);
  });

  testWidgets('the theme row opens the group’s theme picker, for its owner', (
    tester,
  ) async {
    final world = await thanked(tester);
    expect(find.text(strings.plusBuyFirstThemeDetail), findsOne);
    await tester.tap(find.text(strings.plusBuyFirstTheme));
    await tester.pumpAndSettle();
    expect(world.outcome, BuyOutcome.bought);
    expect(
      tester.widget<GroupThemeScreen>(find.byType(GroupThemeScreen)).groupId,
      world.groupId,
    );
  });

  testWidgets('a member who bought it, and can’t pick one, isn’t offered a '
      'theme', (tester) async {
    await thanked(tester, me: alex);
    expect(find.text(strings.plusBuyFirstPhotos), findsOne);
    expect(find.text(strings.plusBuyFirstTheme), findsNothing);
  });

  testWidgets('the icon row opens App icon', (tester) async {
    final world = await thanked(tester);
    await tester.ensureVisible(find.text(strings.plusBuyFirstIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.plusBuyFirstIcon));
    await tester.pumpAndSettle();
    expect(world.outcome, BuyOutcome.bought);
    expect(find.byType(AppIconScreen), findsOne);
  });

  testWidgets('a row that leads nowhere isn’t there, nor the heading over '
      'none', (tester) async {
    await thanked(tester, past: false, swapsIcon: false, me: alex);
    expect(find.text(strings.plusBuyFirstPhotos), findsNothing);
    expect(find.text(strings.plusBuyFirstIcon), findsNothing);
    expect(
      find.textContaining(RegExp('good first things', caseSensitive: false)),
      findsNothing,
    );
    expect(find.text(strings.plusBuyDone), findsWidgets);
  });

  testWidgets('more than seven show seven faces and how many more', (
    tester,
  ) async {
    CrewMember member(int i) => CrewMember(
      id: 'person-$i',
      firstName: 'Person $i',
      birthMonth: 1,
      birthDay: 1,
      role: i == 0 ? CrewRole.owner : CrewRole.member,
      joinedAt: DateTime.utc(2026),
      joinOrder: i,
    );
    await pumpComponent(
      tester,
      ThanksFaces(
        group: CrewGroup(
          id: 'g',
          name: 'The Usuals',
          ownerId: 'person-0',
          members: [for (var i = 0; i < 10; i++) member(i)],
        ),
        myId: 'person-4',
      ),
    );
    await tester.pumpAndSettle();
    final faces = tester.widgetList<AppAvatar>(find.byType(AppAvatar));
    expect(faces, hasLength(PlusBuyAmounts.facesMost));
    // You first.
    expect(faces.first.personId, 'person-4');
    expect(find.text('+3'), findsOne);
  });

  testWidgets('with the stand-in store it goes from the plan to the thank-you '
      'by itself', (tester) async {
    final world = BuyWorld();
    final store = StandInPlusStore(
      world.passes,
      openGroupId: () => ProviderScope.containerOf(
        tester.element(find.byType(BuyScreen)),
      ).read(plusBuyOpenProvider)?.groupId,
    );
    addTearDown(store.dispose);
    world.passes.onTestPass = (_, _) => world.world.groupLimits
      ..limits = fakePlusGroupLimits
      ..passChanged();
    await world.open(tester, standIn: store);
    await tester.tap(getYearly);
    await tester.pumpAndSettle();
    expect(find.byType(ThanksView), findsOne);
    await tester.tap(find.widgetWithText(AppButton, strings.plusBuyDone));
    await tester.pumpAndSettle();
    expect(world.outcome, BuyOutcome.bought);
  });
}
