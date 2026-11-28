import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/profile/profile_draft.dart';

void main() {
  test(
    'trims the first name, because the server refuses spaces at the ends',
    () {
      final draft = ProfileDraft(
        firstName: ' \tSam \n',
        birthMonth: 5,
        birthDay: 4,
      );
      expect(draft.firstName, 'Sam');
      expect(draft.birthYear, isNull);
    },
  );

  test('two drafts with the same fields are equal', () {
    expect(
      ProfileDraft(
        firstName: 'Sam',
        birthMonth: 5,
        birthDay: 4,
        birthYear: 1990,
      ),
      ProfileDraft(
        firstName: 'Sam ',
        birthMonth: 5,
        birthDay: 4,
        birthYear: 1990,
      ),
    );
  });
}
