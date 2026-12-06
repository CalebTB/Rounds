import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth_providers.dart';
import '../captcha_tokens_provider.dart';
import 'test_people.dart';

/// The "Sign in as" list's state: the id of the person being signed in,
/// or null while nothing is happening.
class SignInAsController extends Notifier<String?> {
  @override
  String? build() => null;

  /// Signs in as [person]. Returns the error when it fails, or null; the
  /// router moves on by itself once the sign-in lands.
  Future<Object?> pick(TestPerson person) async {
    if (state != null) return null;
    state = person.id;
    try {
      final token = await ref.read(captchaTokensProvider).next();
      if (!ref.mounted) return null;
      await ref.read(signInAsProvider).signInAs(person, captchaToken: token);
      return null;
    } catch (error) {
      return error;
    } finally {
      if (ref.mounted) state = null;
    }
  }
}

final signInAsControllerProvider =
    NotifierProvider<SignInAsController, String?>(SignInAsController.new);
