// The amount in whole cents, the split, and the Which event? lines.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/avatar/avatar_color.dart';
import 'package:rounds/features/expense_form/expense_amount.dart';
import 'package:rounds/features/expense_form/expense_event_choice.dart';
import 'package:rounds/features/expense_form/expense_event_words.dart';
import 'package:rounds/features/expense_form/expense_form.dart';
import 'package:rounds/features/expense_form/split_person.dart';

import '../../support/app_harness.dart';

const today = CalendarDay(2026, 11, 27); // A Friday.

String when(CalendarDay day, {int firstWeekday = DateTime.sunday}) =>
    expenseEventWhen(strings, day, today: today, firstWeekday: firstWeekday);

TextEditingValue typed(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

String afterKey(String before, String after, {int? maxCents}) =>
    ExpenseAmount.formatter(
      maxCents: () => maxCents,
    ).formatEditUpdate(typed(before), typed(after)).text;

const people = [
  SplitPerson(id: 'sam', name: 'Sam', color: AvatarColor.plum),
  SplitPerson(id: 'jordan', name: 'Jordan', color: AvatarColor.sunny),
  SplitPerson(id: 'alex', name: 'Alex', color: AvatarColor.mint),
];

void main() {
  group('the amount', () {
    test('is read as whole cents, never a float', () {
      expect(ExpenseAmount.centsOf(''), 0);
      expect(ExpenseAmount.centsOf('.'), 0);
      expect(ExpenseAmount.centsOf('96'), 9600);
      expect(ExpenseAmount.centsOf('12.5'), 1250);
      expect(ExpenseAmount.centsOf('0.07'), 7);
      expect(ExpenseAmount.centsOf('10.10'), 1010);
    });

    test('is typed back as it was', () {
      expect(ExpenseAmount.typedOf(9600), '96');
      expect(ExpenseAmount.typedOf(1250), '12.50');
      expect(ExpenseAmount.typedOf(7), '0.07');
    });

    test('takes digits, one point, two decimals, a comma as the point, '
        'and stops at the limit', () {
      expect(afterKey('12', '12a'), '12');
      expect(afterKey('12.5', '12.5.'), '12.5');
      expect(afterKey('12.50', '12.505'), '12.50');
      expect(afterKey('12', '12,'), '12.');
      expect(afterKey('0', '07'), '7');
      expect(afterKey('0', '0.'), '0.');
      expect(afterKey('9999', '99999', maxCents: 1000000), '9999');
      expect(afterKey('1000', '10000', maxCents: 1000000), '10000');
    });
  });

  group('the split', () {
    ExpenseForm form() => ExpenseForm(
      payerId: 'sam',
      people: people,
      event: const ExpenseEventChoice(
        id: 'e',
        title: 'Friendsgiving',
        goingIds: ['jordan', 'gone'],
      ),
    );

    test('picking the event picks the payer and the members going', () {
      final split = form();
      expect(split.picked, {'sam', 'jordan'});
      expect(split.someoneElseIn, isTrue);
    });

    test(r'$10 three ways is 333 cents each, the extra cent on the payer', () {
      final split = form()..toggle('alex');
      split.amount.text = '10';
      expect(split.count, 3);
      expect(split.eachCents, 333);
    });

    test('it needs an amount, what it was for and the event, and someone '
        'besides the payer', () {
      final split = form();
      expect(split.complete, isFalse);
      split.amount.text = '10';
      split.note.text = '  ';
      expect(split.complete, isFalse);
      split.note.text = 'Ice';
      expect(split.ready, isTrue);
      split.toggle('jordan');
      expect(split.complete, isTrue);
      expect(split.ready, isFalse);
    });
  });

  group('when an event is, in the sheet', () {
    setUpAll(() => initializeDateFormatting('en'));

    test('ahead: today, tomorrow, this week, next week, then the date', () {
      expect(when(today), 'Today');
      expect(when(const CalendarDay(2026, 11, 28)), 'Tomorrow');
      expect(when(const CalendarDay(2026, 12, 3)), 'Next Thursday');
      expect(when(const CalendarDay(2026, 12, 6)), 'Dec 6');
      expect(when(const CalendarDay(2027, 1, 2)), 'Jan 2, 2027');
    });

    test('this week by the phone\'s own first weekday', () {
      const wednesday = CalendarDay(2026, 12, 2);
      expect(
        expenseEventWhen(
          strings,
          wednesday,
          today: const CalendarDay(2026, 11, 29), // A Sunday.
          firstWeekday: DateTime.sunday,
        ),
        'This Wednesday',
      );
      expect(
        expenseEventWhen(
          strings,
          wednesday,
          today: const CalendarDay(2026, 11, 29),
          firstWeekday: DateTime.monday,
        ),
        'Next Wednesday',
      );
    });

    test('back: yesterday, days, last week, weeks, last month, the date', () {
      expect(when(const CalendarDay(2026, 11, 26)), 'Yesterday');
      expect(when(const CalendarDay(2026, 11, 24)), '3 days ago');
      expect(when(const CalendarDay(2026, 11, 18)), 'Last week');
      expect(when(const CalendarDay(2026, 11, 12)), '2 weeks ago');
      expect(when(const CalendarDay(2026, 10, 17)), 'Last month');
      expect(when(const CalendarDay(2026, 9, 1)), 'Sep 1');
      expect(when(const CalendarDay(2025, 12, 31)), 'Dec 31, 2025');
    });
  });
}
