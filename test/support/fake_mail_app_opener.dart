import 'package:rounds/core/mail/mail_app_opener.dart';

/// The phone's mail app in a test: it counts each time it was asked for,
/// and opens, unless [opens] is false.
class FakeMailAppOpener implements MailAppOpener {
  bool opens = true;
  int opened = 0;

  @override
  Future<bool> open() async {
    opened++;
    return opens;
  }
}
