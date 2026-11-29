import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_profile_repository.dart';

/// Taylor, a brand-new test person: no profile and no group.
final taylor = testPeople[6];

/// Pumps the app signed in as Taylor with no profile, so it opens on Your
/// profile. Returns the profiles, to read what was saved.
Future<FakeProfileRepository> pumpYourProfile(
  WidgetTester tester, {
  FakeProfileRepository? profiles,
  FakeLimitsRepository? limits,
  Phone phone = everydayPhone,
  double textScale = 1,
  bool settle = true,
}) async {
  final auth = FakeAuth.signedInAs(taylor);
  final saved = profiles ?? FakeProfileRepository();
  await pumpApp(
    tester,
    auth: auth,
    profiles: saved,
    crew: FakeCrewRepository(caller: () => auth.current?.id, profiles: saved),
    limits: limits,
    phone: phone,
    textScale: textScale,
    settle: settle,
  );
  return saved;
}

/// The text field labelled [label].
Finder fieldLabelled(String label) =>
    find.widgetWithText(AppTextField, label).first;

Finder get nameField => fieldLabelled(strings.profileFirstNameLabel);
Finder get dayField => fieldLabelled(strings.profileDayLabel);
Finder get yearField => fieldLabelled(strings.profileYearLabel);
Finder get monthField => find.byType(AppMonthField);
Finder get continueButton => find.byType(AppButton);

/// iPhone: the birthday field labelled [label], which opens the date wheel
/// (decision 31).
Finder pickerLabelled(String label) =>
    find.widgetWithText(AppPickerField, label).first;

Finder get monthPicker => pickerLabelled(strings.profileMonthLabel);
Finder get dayPicker => pickerLabelled(strings.profileDayLabel);
Finder get yearPicker => pickerLabelled(strings.profileYearLabel);

/// What the iPhone birthday field [field] shows, or null for nothing yet.
String? valueIn(WidgetTester tester, Finder field) =>
    tester.widget<AppPickerField>(field).value;

/// iPhone: taps [field] (the day unless named) to open the date wheel,
/// once the screen has settled and the field is scrolled into view.
Future<void> openWheel(WidgetTester tester, [Finder? field]) async {
  final from = field ?? dayPicker;
  await tester.pumpAndSettle();
  await tester.ensureVisible(from);
  await tester.pumpAndSettle();
  await tester.tap(from);
  await tester.pumpAndSettle();
}

/// The editable text inside [field].
Finder editableIn(Finder field) =>
    find.descendant(of: field, matching: find.byType(EditableText));

/// What [field] holds.
String textIn(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(editableIn(field)).controller.text;

/// Whether [field] has the keyboard.
bool hasFocus(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(editableIn(field)).focusNode.hasFocus;

/// Types [text] into [field], which takes the focus.
Future<void> type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(editableIn(field), text);
  await tester.pump();
}

/// Moves the focus off whatever field has it, as tapping elsewhere does.
Future<void> leaveField(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Picks [month] by name from the month list (the Android menu, the
/// default test platform).
///
/// It lets the screen settle first, as a person waits for it to: an error
/// line still leaving above the field would move it after the scroll.
Future<void> pickMonth(WidgetTester tester, String month) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(monthField);
  await tester.pumpAndSettle();
  await tester.tap(monthField);
  await tester.pumpAndSettle();
  // At large text the menu is taller than the screen and scrolls.
  final item = find.text(month).last;
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> pressContinue(WidgetTester tester, {bool settle = true}) async {
  await tester.ensureVisible(continueButton);
  await tester.tap(continueButton);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Fills in a valid profile: Caleb, March 9, no year.
Future<void> fillIn(WidgetTester tester) async {
  await type(tester, nameField, 'Caleb');
  await pickMonth(tester, 'March');
  await type(tester, dayField, '9');
  await leaveField(tester);
}

/// The colour of [field]'s ring.
Color ringOf(WidgetTester tester, Finder field) {
  final box = tester.widget<Container>(
    find.descendant(
      of: field,
      matching: find.byWidgetPredicate(
        (widget) => widget is Container && widget.foregroundDecoration != null,
      ),
    ),
  );
  final border = (box.foregroundDecoration! as BoxDecoration).border! as Border;
  return border.top.color;
}

/// How far [field]'s box is pushed sideways now, the most of any shake
/// around it. For the birthday, any of its three fields.
double sideways(WidgetTester tester, [Finder? field]) {
  final moves = tester.widgetList<Transform>(
    find.ancestor(of: field ?? monthField, matching: find.byType(Transform)),
  );
  return moves.fold(
    0,
    (most, move) => move.transform.getTranslation().x.abs() > most
        ? move.transform.getTranslation().x.abs()
        : most,
  );
}

/// The most [field] (the birthday unless named) moves sideways over the
/// next [frames] frames.
Future<double> mostSideways(
  WidgetTester tester, {
  Finder? field,
  int frames = 30,
}) async {
  var most = 0.0;
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    final now = sideways(tester, field);
    if (now > most) most = now;
  }
  return most;
}
