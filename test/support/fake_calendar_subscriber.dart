import 'package:rounds/core/calendar/calendar_subscriber.dart';

/// The phone's calendar subscribe prompt in a test: it records each
/// `webcal://` link offered and takes it, unless [takes] is false.
class FakeCalendarSubscriber implements CalendarSubscriber {
  bool takes = true;
  final offered = <Uri>[];

  @override
  Future<bool> subscribe(Uri webcal) async {
    offered.add(webcal);
    return takes;
  }
}
