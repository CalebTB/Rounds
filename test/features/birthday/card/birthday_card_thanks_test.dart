// bday-1, Part D: Say thanks (Builds 15, Done when 10) in the whole app on
// fakes: it closes the card and opens that group's crew chat over Home,
// with the thanks in the message box, and sends nothing by itself.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/birthday/birthday_models.dart';
import 'package:rounds/features/birthday/card/birthday_card_opener.dart';
import 'package:rounds/features/birthday/card/birthday_card_page.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../../support/app_harness.dart';
import '../../../support/fake_birthday_repository.dart';
import '../../chat/chat_test_kit.dart';
import '../../chat/crew_chat_kit.dart' show settleFor;

void main() {
  testWidgets('Say thanks opens the crew chat with the thanks in the box, '
      'unsent', (tester) async {
    final world = ChatWorld(sam);
    final birthdays = FakeBirthdayRepository(
      caller: () => world.auth.current?.id,
    );
    birthdays.today[sam.id] = [
      BirthdayCard(
        planId: 'sams-card',
        groupId: world.groupId,
        groupName: 'The Usuals',
        birthday: CalendarDay.of(world.clock.now()),
        notes: priyaCardNotes,
      ),
    ];
    await pumpApp(
      tester,
      auth: world.auth,
      crew: world.crew,
      events: world.events,
      limits: world.limits,
      chat: world.chat,
      headcounts: world.headcounts,
      chatPolls: world.chatPolls,
      chatOutbox: world.outbox,
      chatCopies: world.copies,
      online: world.online,
      clock: world.clock,
      timeZone: zone,
      ids: world.ids,
      birthdays: birthdays,
    );

    unawaited(
      const BirthdayCardOpener().open(
        tester.element(find.byType(HomeScreen)),
        'sams-card',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.birthdayEnvelopeOpen));
    await tester.pumpAndSettle();
    expect(birthdays.opened, ['sams-card']);

    final thanks = find.text(strings.birthdayCardSayThanks);
    await tester.scrollUntilVisible(
      thanks,
      200,
      scrollable: find
          .descendant(
            of: find.byType(BirthdayCardPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(thanks);
    // An empty crew chat's faces drift on and never settle.
    await settleFor(tester);

    expect(find.byType(BirthdayCardPage), findsNothing);
    expect(find.byType(ChatScreen), findsOneWidget);
    final box = tester.widget<EditableText>(find.byType(EditableText));
    expect(box.controller.text, strings.birthdayCardThanksDraft);
    expect(world.chat.sends, isEmpty);
  });
}
