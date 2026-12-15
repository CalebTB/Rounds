// Split the cost's test kit (money-1, Part C): the boards' offer, eight
// who came with Sam hosting, and the fields and buttons the tests reach.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/split/came_person.dart';
import 'package:rounds/features/split/split_offer.dart';
import 'package:rounds/features/split/split_offer_card.dart';
import 'package:rounds/features/split/split_screen.dart';
import 'package:rounds/features/split/split_share_tile.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../events/events_support.dart' show saturday;

/// A guest who claimed an account and was Going: the eighth who came.
const robin = CamePerson(
  id: '00000000-0000-4000-8000-0000000000a8',
  name: 'Robin',
  isHost: false,
);

/// Everyone who came when [host] hosted: them first, then the other six
/// test people and Robin, as `my_split_offers` sends them.
List<CamePerson> cameWith(TestPerson host) => [
  CamePerson(id: host.id, name: host.firstName, isHost: true),
  for (final person in testPeople)
    if (person.id != host.id)
      CamePerson(id: person.id, name: person.firstName, isHost: false),
  robin,
];

/// The end of Friday, Nov 27, in Central: the start of the boards'
/// Saturday, so the event was "last night".
final fridayEnds = FakeTimeZone.central.momentAt(saturday);

/// [host]'s offer for [title] on [eventId], in [groupId] (null for a
/// one-off), with [came] (eight, [cameWith]) unless said.
SplitOffer offerOf(
  TestPerson host, {
  String eventId = 'taco-night',
  String title = 'Taco night',
  String? groupId,
  DateTime? endsAt,
  List<CamePerson>? came,
}) => SplitOffer(
  eventId: eventId,
  groupId: groupId,
  title: title,
  endsAt: endsAt ?? fridayEnds,
  came: came ?? cameWith(host),
);

/// The offer cards on screen.
Finder get offerCards => find.byType(SplitOfferCard);

/// [label]'s button, the first of its faces.
Finder buttonOf(String label) => find.widgetWithText(AppButton, label).first;

/// The split screen.
Finder get splitScreen => find.byType(SplitScreen);

/// The typing part of "What it was for".
Finder get splitNoteField => find.descendant(
  of: find.widgetWithText(AppTextField, strings.splitNoteLabel),
  matching: find.byType(EditableText),
);

/// The typing part of "Total".
Finder get splitTotalField => find.descendant(
  of: find.widgetWithText(AppTextField, strings.splitTotalLabel),
  matching: find.byType(EditableText),
);

/// [name]'s tile under Who came.
Finder shareTile(String name) =>
    find.widgetWithText(SplitShareTile, name).first;

/// Types [text] in what it was for.
Future<void> typeSplitNote(WidgetTester tester, String text) async {
  await tester.ensureVisible(splitNoteField);
  await tester.enterText(splitNoteField, text);
  await tester.pump();
}

/// Types [text] as the total, then puts the keyboard away, so it reads
/// with its cents.
Future<void> typeSplitTotal(WidgetTester tester, String text) async {
  await tester.ensureVisible(splitTotalField);
  await tester.showKeyboard(splitTotalField);
  await tester.enterText(splitTotalField, text);
  await tester.pump();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Taps [finder] once it is in view, and lets it settle.
Future<void> tapShownSettled(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
