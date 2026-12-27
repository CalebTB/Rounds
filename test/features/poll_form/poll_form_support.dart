import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/poll_form/add_day_tile.dart';
import 'package:rounds/features/poll_form/offered_day_tile.dart';
import 'package:rounds/features/poll_form/start_poll_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_polls_repository.dart';
import '../../support/fake_time_zone.dart';
import '../event_form/event_form_support.dart';

export '../event_form/event_form_support.dart';

/// A [FormWorld] with the polls it sends kept in [polls], and the phone's
/// zone named [zoneName] (Chicago unless given).
class PollWorld {
  PollWorld({TestPerson? person, String groupName = 'The Usuals'})
    : form = FormWorld(person: person, groupName: groupName) {
    polls = FakePollsRepository(form.events);
  }

  final FormWorld form;
  late final FakePollsRepository polls;
  final zoneName = FakeZoneName();

  /// What each group has: a free group's limits unless a test says
  /// otherwise (limits-1).
  final groupLimits = FakeGroupLimitsRepository();

  /// Pumps the app on the tabs, signed in, on [phone] at [textScale].
  Future<void> pump(
    WidgetTester tester, {
    PhoneTimeZone? timeZone,
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) => pumpApp(
    tester,
    auth: form.auth,
    crew: form.crew,
    events: form.events,
    polls: polls,
    limits: form.limits,
    groupLimits: groupLimits,
    clock: form.clock,
    timeZone: timeZone,
    zoneName: zoneName,
    ids: form.ids,
    phone: phone,
    textScale: textScale,
    settle: settle,
  );
}

/// Opens Start a poll over [tab] (Home unless named), as the New event
/// sheet's Poll the group does.
Future<void> openPoll(
  WidgetTester tester, {
  String tab = AppRoutes.home,
  bool settle = true,
}) async {
  final router = routerOf(tester);
  if (locationOf(tester) != tab) {
    router.go(tab);
    await tester.pumpAndSettle();
  }
  router.push(AppRoutes.newPoll);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Finder get pollScreen => find.byType(StartPollScreen);

/// The Add tile and the offered days' tiles.
Finder get addTile => find.byType(AddDayTile);
Finder get dayTiles => find.byType(OfferedDayTile);

/// The remove badge of the day a screen reader calls [said] ("Friday,
/// December 4").
Finder removeBadge(String said) => find.bySemanticsLabel('Remove $said');

/// What the offered days' tiles say to a screen reader, in order.
List<String> offeredDays(WidgetTester tester) => [
  for (final tile in tester.widgetList<OfferedDayTile>(dayTiles))
    strings.pollFormDay(tile.day.toDateTime()),
];

/// Android: opens Material's date picker from the Add tile, picks [day]
/// of the month showing, and taps OK.
Future<void> addDayOnAndroid(WidgetTester tester, int day) async {
  await tapShown(tester, addTile);
  await tester.tap(inPicker(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(materialOk(tester)));
  await tester.pumpAndSettle();
}

/// The hint under Send poll until it can be pressed, at the fake limits.
String get pollHint => strings.pollFormHint(2, 5);

/// [finder] inside the open date picker, not the form under it.
Finder inPicker(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);
