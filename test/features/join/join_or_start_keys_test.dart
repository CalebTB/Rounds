// Join or start a group's keyboard keys, through the real router on fakes:
// the code field's key is Join on iPhone and Go on Android, which has no
// Join key, and each joins; the name field's Done starts. A key on an empty
// field only puts the keyboard away, and never sends the other field's try.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';

import '../../support/app_harness.dart';
import 'join_or_start_test_world.dart';

/// The keys Android's keyboards take. Flutter won't open the keyboard
/// there for any other (`TextInput.attach`, in debug builds).
const androidKeys = {
  TextInputAction.none,
  TextInputAction.unspecified,
  TextInputAction.done,
  TextInputAction.send,
  TextInputAction.go,
  TextInputAction.search,
  TextInputAction.next,
  TextInputAction.previous,
  TextInputAction.newline,
};

void main() {
  testWidgets('on iPhone the code field\'s key is Join, and it joins', (
    tester,
  ) async {
    final world = await openJoin(tester);
    expect(keyOf(tester, codeField), TextInputAction.join);

    await typeInto(tester, codeField, liveCode);
    await tester.testTextInput.receiveAction(TextInputAction.join);
    await tester.pumpAndSettle();

    expect(world.crew.joinedWith, [liveCode]);
    expect(find.byType(HomeScreen), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('on Android every key is one its keyboards take: the code '
      'field\'s is Go, and it joins', (tester) async {
    final world = await openJoin(tester);
    expect(keyOf(tester, codeField), TextInputAction.go);
    expect(androidKeys, contains(keyOf(tester, groupNameField)));

    await typeInto(tester, codeField, liveCode);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();

    expect(world.crew.joinedWith, [liveCode]);
    expect(find.byType(HomeScreen), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('the name field\'s Done starts the group', (tester) async {
    final world = await openJoin(tester);
    expect(keyOf(tester, groupNameField), TextInputAction.done);

    await typeInto(tester, groupNameField, 'The Usuals');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(world.crew.started, ['The Usuals']);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('the code field\'s key with no code only puts the keyboard '
      'away: the typed group name isn\'t started', (tester) async {
    final world = await openJoin(tester);
    await typeInto(tester, groupNameField, 'The Usuals');
    await focus(tester, codeField);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.testTextInput.receiveAction(keyOf(tester, codeField));
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(world.crew.started, isEmpty);
    expect(world.crew.groupOf(taylor.id), isNull);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
    expect(buttonOf(tester).loading, isFalse);
    expect(buttonOf(tester).label, strings.joinCreateGroup('The Usuals'));
  });

  testWidgets('the name field\'s Done with no name only puts the keyboard '
      'away: the typed code isn\'t joined', (tester) async {
    final world = await openJoin(tester);
    await typeInto(tester, codeField, liveCode);
    await focus(tester, groupNameField);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(world.crew.joinedWith, isEmpty);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);
    expect(buttonOf(tester).label, strings.joinJoinGroup);
  });
}
