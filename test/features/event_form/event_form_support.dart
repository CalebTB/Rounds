import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/app.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/navigation/app_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/edit_event_screen.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_circles_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_one_offs_repository.dart';
import '../../support/fake_share_sheet.dart';

/// Sam, the group's owner, and Jordan, another of the seven.
final sam = testPeople[0];
final jordan = testPeople[1];

/// The ids a [FormWorld]'s phone picks for new events, in order: the
/// first Create form opened gets [firstNewEventId].
const firstNewEventId = 'new-event-1';
const secondNewEventId = 'new-event-2';

/// Everything a form test reads back: who is signed in, the crew, the
/// events, the group's id and the ids the phone picks. All seven test
/// people are in one group, Sam its owner, named [groupName] ("The Usuals"
/// unless given). New ids are [newIds], then seeded ones.
class FormWorld {
  FormWorld({
    TestPerson? person,
    Clock? clock,
    FakeLimitsRepository? limits,
    String groupName = 'The Usuals',
    List<String> newIds = const [firstNewEventId, secondNewEventId],
  }) : auth = FakeAuth.signedInAs(person ?? sam),
       clock = clock ?? FakeClock(testToday),
       limits = limits ?? FakeLimitsRepository(),
       ids = FakeIdMaker(newIds) {
    crew = FakeCrewRepository(caller: () => auth.current?.id, clock: this.clock)
      ..addGroup(
        name: groupName,
        members: [for (final person in testPeople) person.id],
      );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: this.clock,
    );
  }

  final FakeAuth auth;
  final Clock clock;
  final FakeLimitsRepository limits;
  final FakeIdMaker ids;
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;

  /// The signed-in person's circles, by group id: none unless a test adds
  /// some.
  final circles = FakeCirclesRepository();

  /// The phone's share sheet, which a one-off's link goes out through.
  final share = FakeShareSheet();

  /// The signed-in person's one-offs and their links (Sprint 17).
  late final oneOffs = FakeOneOffsRepository(caller: () => auth.current?.id);

  /// The Usuals' id.
  String get groupId => crew.groupOf(sam.id)!;

  /// Puts an event Sam made in place: Friendsgiving, by default on
  /// Saturday, December 12, 2026 with no time.
  String addSamsEvent({
    String title = 'Friendsgiving',
    EventStart? start,
    String? note,
    String? placeName,
    String? address,
    bool secretSanta = false,
    bool bringListOn = false,
  }) => events.addEvent(
    groupId: groupId,
    creatorId: sam.id,
    title: title,
    start: start ?? const StartsOn(december12),
    note: note,
    placeName: placeName,
    address: address,
    secretSanta: secretSanta,
    bringListOn: bringListOn,
  );

  /// Pumps the app on the tabs, signed in, on [phone] at [textScale].
  Future<void> pump(
    WidgetTester tester, {
    PhoneTimeZone? timeZone,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    circles: circles,
    limits: limits,
    share: share,
    oneOffs: oneOffs,
    clock: clock,
    timeZone: timeZone,
    ids: ids,
    phone: phone,
    textScale: textScale,
  );
}

/// A day with no event on it, two weeks after the test day.
const december12 = CalendarDay(2026, 12, 12);

/// The app's router.
GoRouter routerOf(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(App)),
).read(routerProvider);

/// Where the app is, pushed screens left out: the tab under a form, or the
/// event page once it opens.
String locationOf(WidgetTester tester) =>
    routerOf(tester).routerDelegate.currentConfiguration.uri.path;

/// Opens Create event over [tab] (Home unless named), as its "+" does.
Future<void> openCreate(WidgetTester tester, {String tab = AppRoutes.home}) =>
    _openOver(tester, tab, AppRoutes.newEvent);

/// Opens Edit event for [eventId] over its page on [tab], as the host's
/// More menu does.
Future<void> openEdit(
  WidgetTester tester,
  String eventId, {
  String tab = AppRoutes.events,
}) async {
  routerOf(tester).go(AppRoutes.eventOn(tab, eventId));
  await tester.pumpAndSettle();
  routerOf(tester).push(AppRoutes.editEvent(eventId));
  await tester.pumpAndSettle();
}

Future<void> _openOver(WidgetTester tester, String tab, String form) async {
  final router = routerOf(tester);
  if (locationOf(tester) != tab) {
    router.go(tab);
    await tester.pumpAndSettle();
  }
  router.push(form);
  await tester.pumpAndSettle();
}

Finder get createScreen => find.byType(NewEventScreen);
Finder get editScreen => find.byType(EditEventScreen);

/// The text field labelled [label].
Finder fieldLabelled(String label) =>
    find.widgetWithText(AppTextField, label).first;

Finder get nameField => fieldLabelled(strings.eventFormNameLabel);
Finder get noteField => fieldLabelled(strings.eventFormNoteLabel);
Finder get placeField => fieldLabelled(strings.eventFormPlaceNameLabel);
Finder get addressField => fieldLabelled(strings.eventFormAddressLabel);

/// Where, by its label: Who's it for is a summary field too (Sprint 17).
Finder get whereField => find.byWidgetPredicate(
  (widget) =>
      widget is AppSummaryField && widget.label == strings.eventFormWhereLabel,
);
Finder get mainButton => find.byType(AppButton).last;

/// The Date and Time rows.
Finder get dateRow =>
    find.widgetWithText(AppListRow, strings.eventFormDateLabel);
Finder get timeRow =>
    find.widgetWithText(AppListRow, strings.eventFormTimeLabel);

/// The × that clears the time.
Finder get clearTime => find.bySemanticsLabel(strings.eventFormClearTime);

/// The Secret Santa switch.
Finder get santaSwitch => _switchFor(strings.eventFormSecretSanta);

/// The Bring list switch, above it.
Finder get bringSwitch => _switchFor(strings.eventFormBringList);

Finder _switchFor(String label) => find.byWidgetPredicate(
  (widget) => widget is AppSwitch && widget.semanticLabel == label,
);

/// The editable text inside [field].
Finder editableIn(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

/// What [field] holds.
String textIn(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(editableIn(field)).controller.text;

/// Types [text] into [field], which takes the focus.
Future<void> type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(editableIn(field), text);
  await tester.pump();
}

/// Taps [finder], once it is scrolled into view, and lets it settle.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Whether the main button can be pressed.
bool mainButtonEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(mainButton).onPressed != null;

/// The words a row shows at its end.
String valueOf(WidgetTester tester, Finder row) => tester
    .widget<AppRowValue>(
      find.descendant(of: row, matching: find.byType(AppRowValue)),
    )
    .text;

/// Android: picks [day] of the month showing in Material's date picker,
/// opened from the Date row, and taps OK.
Future<void> pickDayOnAndroid(WidgetTester tester, int day) async {
  await tapShown(tester, dateRow);
  await tester.tap(find.text('$day'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(materialOk(tester)));
  await tester.pumpAndSettle();
}

/// Android: opens Material's time picker from the Time row, types [hour]
/// (1 to 12) and [minute] in its keyboard mode, picks AM or PM, and taps
/// OK.
Future<void> pickTimeOnAndroid(
  WidgetTester tester, {
  required int hour,
  required int minute,
  required bool pm,
}) async {
  await tapShown(tester, timeRow);
  final material = MaterialLocalizations.of(
    tester.element(find.byType(TimePickerDialog)),
  );
  await tester.tap(find.byTooltip(material.inputTimeModeButtonLabel));
  await tester.pumpAndSettle();
  final fields = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), '$hour');
  await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(
    find.text(
      pm
          ? material.postMeridiemAbbreviation
          : material.anteMeridiemAbbreviation,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(material.okButtonLabel));
  await tester.pumpAndSettle();
}

String materialOk(WidgetTester tester) =>
    MaterialLocalizations.of(tester.element(find.byType(Dialog))).okButtonLabel;

/// Fills the Where sheet with [place] and [address], opened from the Where
/// field, and taps Done.
Future<void> fillWhere(
  WidgetTester tester, {
  String? place,
  String? address,
}) async {
  await tapShown(tester, whereField);
  if (place != null) await type(tester, placeField, place);
  if (address != null) await type(tester, addressField, address);
  await tester.tap(find.text(strings.eventFormWhereDone));
  await tester.pumpAndSettle();
}
