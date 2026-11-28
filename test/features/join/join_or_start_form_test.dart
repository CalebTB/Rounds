// What the main button on Join or start a group does with what is typed:
// nothing, join or start, and the field edited last when both have text.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/join/join_or_start_form.dart';
import 'package:rounds/features/join/join_try.dart';

void main() {
  const empty = JoinOrStartForm();

  test('with nothing typed there is nothing to do', () {
    expect(empty.next, isNull);
    expect(empty.withCode('').next, isNull);
    expect(empty.withGroupName('').next, isNull);
  });

  test('a code alone joins with it, as typed', () {
    expect(empty.withCode('k7q-2xm').next, const JoinTry.join('k7q-2xm'));
  });

  test('spaces and hyphens alone are not a code', () {
    expect(empty.withCode(' - -  ').hasCode, isFalse);
    expect(empty.withCode(' - -  ').next, isNull);
  });

  test('a group name alone starts it, trimmed; spaces alone are not a '
      'name', () {
    expect(
      empty.withGroupName('  The Usuals ').next,
      const JoinTry.start('The Usuals'),
    );
    expect(empty.withGroupName('   ').next, isNull);
  });

  test('with both typed, the field edited last wins', () {
    final codeThenName = empty.withCode('K7Q2XM').withGroupName('The Usuals');
    expect(codeThenName.next, const JoinTry.start('The Usuals'));

    final nameThenCode = codeThenName.withCode('K7Q2XN');
    expect(nameThenCode.next, const JoinTry.join('K7Q2XN'));

    expect(
      nameThenCode.editedLast(JoinField.groupName).next,
      const JoinTry.start('The Usuals'),
    );
  });

  test('emptying the field edited last hands the button to the other', () {
    final form = empty
        .withCode('K7Q2XM')
        .withGroupName('The Usuals')
        .withGroupName('');
    expect(form.next, const JoinTry.join('K7Q2XM'));
  });

  test('a refused code counts the try, and editing the code clears it', () {
    final refused = empty
        .withCode('7Q2X')
        .workingOn(const JoinTry.join('7Q2X'))
        .codeRefused(CodeProblem.notFound);
    expect(refused.working, isNull);
    expect(refused.codeProblem, CodeProblem.notFound);
    expect(refused.codeTries, 1);

    final again = refused.codeRefused(CodeProblem.notFound);
    expect(again.codeTries, 2);

    final edited = again.withCode('7Q2XM');
    expect(edited.codeProblem, isNull);
    expect(edited.codeTries, 2);
  });

  test('a problem stays with its own field', () {
    final both = empty
        .withCode('7Q2X')
        .codeRefused(CodeProblem.expired)
        .withGroupName('The Usuals')
        .groupNameRefused(GroupNameProblem.refused);
    expect(both.codeProblem, CodeProblem.expired);
    expect(both.groupNameProblem, GroupNameProblem.refused);

    final nameEdited = both.withGroupName('The Usual');
    expect(nameEdited.groupNameProblem, isNull);
    expect(nameEdited.codeProblem, CodeProblem.expired);
  });

  test('a field still holds its try until that field is edited', () {
    const join = JoinTry.join('k7q-2xm');
    const start = JoinTry.start('The Usuals');
    final form = empty.withCode('k7q-2xm').withGroupName(' The Usuals ');
    expect(form.stillHolds(join), isTrue);
    expect(form.stillHolds(start), isTrue);

    expect(form.withGroupName('Book club').stillHolds(join), isTrue);
    expect(form.withCode('K7Q2XM').stillHolds(join), isFalse);
    expect(form.withGroupName('The Usuals 2').stillHolds(start), isFalse);
  });

  test('typing while a try waits keeps it waiting', () {
    const attempt = JoinTry.join('K7Q2XM');
    final form = empty.withCode('K7Q2XM').workingOn(attempt);
    expect(form.withCode('K7Q2X').working, attempt);
    expect(form.withGroupName('The').working, attempt);
    expect(form.idle().working, isNull);
  });
}
