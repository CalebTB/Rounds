// The ways in (decision 2): email only, until Apple and Google work, so no
// screen shows a button that does nothing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/sign_in_method.dart';

void main() {
  test('only email is switched on', () {
    expect(SignInMethod.email.isOn, isTrue);
    expect(SignInMethod.apple.isOn, isFalse);
    expect(SignInMethod.google.isOn, isFalse);
  });

  test('the screens are offered email alone', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(SignInMethod.offered, [SignInMethod.email]);
    expect(container.read(signInMethodsProvider), [SignInMethod.email]);
  });
}
