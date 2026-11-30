import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/phone_zone_name.dart';

/// A phone in a zone a fixed [offset] from UTC, with no daylight saving: a
/// test's way to put the phone in Central or Eastern, since Dart can't
/// change a running test's zone by itself (`.claude/rules/tests.md`).
///
/// Right for November and December in the US. Give its tests a clock at an
/// exact moment, such as `FakeClock(FakeTimeZone.central.momentAt(...))`:
/// `testToday` is noon on the machine's own clock, which can be another day
/// here.
class FakeTimeZone implements PhoneTimeZone {
  const FakeTimeZone(this.offset);

  /// US Central in the winter: six hours behind UTC.
  static const central = FakeTimeZone(Duration(hours: -6));

  /// US Eastern in the winter: five hours behind UTC.
  static const eastern = FakeTimeZone(Duration(hours: -5));

  final Duration offset;

  /// A UTC `DateTime` whose fields are this zone's clock: what intl formats.
  @override
  DateTime wallClock(DateTime moment) => moment.toUtc().add(offset);

  @override
  DateTime momentAt(CalendarDay day, [ClockTime time = ClockTime.midnight]) =>
      DateTime.utc(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      ).subtract(offset);
}

/// A phone whose zone is called [name], or can't say ([name] null), in
/// place of `flutter_timezone` (`phoneZoneNameProvider`). Counts its reads.
class FakeZoneName implements PhoneZoneName {
  FakeZoneName([this.name = 'America/Chicago']);

  String? name;
  int reads = 0;

  @override
  Future<String?> read() async {
    reads++;
    return name;
  }
}
