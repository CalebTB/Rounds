// The wheels' columns follow the phone's region, from intl's patterns
// (Sprint 1, decisions 22 and 31), and the phone's clock setting.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/widgets/wheels/picked_date.dart';
import 'package:rounds/core/widgets/wheels/wheel_order.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('a date: month, day, year in the US; day, month, year in the UK', () {
    const us = [DatePart.month, DatePart.day, DatePart.year];
    const uk = [DatePart.day, DatePart.month, DatePart.year];
    expect(dateWheelOrder('en_US'), us);
    expect(dateWheelOrder('en'), us);
    expect(dateWheelOrder('en_GB'), uk);
    // Other regions follow their own patterns, with no list of countries.
    expect(dateWheelOrder('en_AU'), uk);
    expect(dateWheelOrder('en_CA'), us);
  });

  test('a time: hour, minute, then AM or PM; or the 24-hour clock alone', () {
    const twelve = [TimePart.hour, TimePart.minute, TimePart.period];
    const twentyFour = [TimePart.hour, TimePart.minute];
    expect(timeWheelOrder('en_US', twentyFourHour: false), twelve);
    expect(timeWheelOrder('en_GB', twentyFourHour: false), twelve);
    expect(timeWheelOrder('en_US', twentyFourHour: true), twentyFour);
    expect(timeWheelOrder('en_GB', twentyFourHour: true), twentyFour);
  });

  test('AM or PM goes first where the region writes it first', () {
    expect(timeWheelOrder('ko', twentyFourHour: false), [
      TimePart.period,
      TimePart.hour,
      TimePart.minute,
    ]);
  });
}
