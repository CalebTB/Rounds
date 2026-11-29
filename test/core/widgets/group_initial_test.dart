// The group letter tile's letter (decision 20): the name's first letter,
// skipping a leading "The", "A" or "An", as the boards draw "The Usuals"
// with a U.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';

void main() {
  test('a leading The, A or An is skipped, in any case', () {
    expect(groupInitial('The Usuals'), 'U');
    expect(groupInitial('the usuals'), 'U');
    expect(groupInitial('THE USUALS'), 'U');
    expect(groupInitial('A Team'), 'T');
    expect(groupInitial('An Evening Crowd'), 'E');
    expect(groupInitial('  The   Usuals  '), 'U');
  });

  test('a name that is only one of those words keeps its first letter', () {
    expect(groupInitial('The'), 'T');
    expect(groupInitial('a'), 'A');
    expect(groupInitial(' An '), 'A');
  });

  test('a word that only starts like one is not skipped', () {
    expect(groupInitial('Theatre Kids'), 'T');
    expect(groupInitial('Andes Hikers'), 'A');
    expect(groupInitial('A-Team'), 'A');
  });

  test('the first letter, upper case; a whole emoji; nothing for no name', () {
    expect(groupInitial('wednesday night'), 'W');
    expect(groupInitial('The 🎉 Crew'), '🎉');
    expect(groupInitial('élan'), 'É');
    expect(groupInitial('   '), '');
    expect(groupInitial(''), '');
  });
}
