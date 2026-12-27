import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/places/recent_place.dart';

import '../../support/app_harness.dart';
import '../../support/fake_recent_places_repository.dart';
import '../event_form/event_form_support.dart';

/// The boards' five places (V2Where), most recently used first.
const boardPlaces = [
  (name: 'Jordan’s place', address: '214 Maple Street, Springfield'),
  (name: 'The Alibi', address: '40 Dock Road, Springfield'),
  (name: 'Sam’s backyard', address: '31 Orchard Lane, Springfield'),
  (name: 'The Wall', address: '88 Canal Street, Springfield'),
  (name: 'Riverside Park', address: null),
];

/// A form test's world with the phone's memory of places and the fake
/// places repository to hand.
class PlacesWorld extends FormWorld {
  PlacesWorld({super.person});

  final memory = MemoryPlacesMemory();
  late final places = FakeRecentPlacesRepository(
    events: events,
    caller: () => auth.current?.id,
  );

  var _made = 0;

  /// Puts an event at a place in the group, made a minute after the last
  /// one added, so the last added is the most recently used.
  String addEventAt(
    String? name, {
    String? address,
    bool cancelled = false,
    String? groupId,
  }) => events.addEvent(
    groupId: groupId ?? this.groupId,
    creatorId: sam.id,
    title: 'Event ${_made + 1}',
    start: const StartsOn(december12),
    placeName: name,
    address: address,
    cancelled: cancelled,
    createdAt: testToday
        .subtract(const Duration(days: 30))
        .add(Duration(minutes: _made++)),
  );

  /// The boards' five places, Jordan's place the most recent.
  void addBoardPlaces() {
    for (final place in boardPlaces.reversed) {
      addEventAt(place.name, address: place.address);
    }
  }

  @override
  Future<void> pump(
    WidgetTester tester, {
    timeZone,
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
    recentPlaces: places,
    placesMemory: memory,
  );

  /// What the phone has taken off Sam's list for the group.
  Map<String, DateTime> get off => memory.off[(sam.id, groupId)] ?? const {};
}

/// A place as the phone keeps it.
RecentPlace place(String? name, {String? address, DateTime? usedAt}) =>
    RecentPlace(
      name: name,
      address: address,
      usedAt: usedAt ?? DateTime.utc(2026, 11, 1),
    );

/// The Recent places heading in the Where sheet.
Finder get recentHeading => find.text(strings.placesRecentHeading);

/// The row of the recent place or match titled [title].
Finder placeRow(String title) => find.widgetWithText(AppMenuRow, title);

/// The row titled [title] that can be tapped now: while something is
/// typed, the match and not the recent place faded out under it.
Finder shownRow(String title) => placeRow(title).hitTestable();

/// The address field, for checking it is folded away (`addressField`
/// takes the first and so needs one).
Finder get anyAddressField =>
    find.widgetWithText(AppTextField, strings.eventFormAddressLabel);

/// The × that takes the place titled [title] off the list.
Finder removeButton(String title) =>
    find.bySemanticsLabel(strings.placesRemove(title));

/// Undo, by the heading.
Finder get undoButton => find.text(strings.placesUndo);

/// The "Use" row for the words typed.
Finder useRow(String typed) => placeRow(strings.placesUseOwn(typed));

/// The titles of the place rows showing, top to bottom.
List<String> shownPlaces(WidgetTester tester) => [
  for (final row in tester.widgetList<AppMenuRow>(
    find.byType(AppMenuRow).hitTestable(),
  ))
    row.title,
];

/// Whether [field] has the keyboard.
bool hasKeyboard(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(editableIn(field)).focusNode.hasFocus;
