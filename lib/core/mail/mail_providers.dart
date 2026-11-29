import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mail_app_opener.dart';
import 'phone_mail_app_opener.dart';

/// What Check your email opens the phone's mail app through.
final mailAppOpenerProvider = Provider<MailAppOpener>(
  (ref) => const PhoneMailAppOpener(),
);
