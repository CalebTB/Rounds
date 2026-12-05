// The ways in (decision 2): email everywhere, Sign in with Apple on an
// iPhone only (Sprint 13), Google not yet. No screen shows a button that
// does nothing.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/sign_in_method.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('email and Apple are switched on, Google is not', () {
    expect(SignInMethod.email.isOn, isTrue);
    expect(SignInMethod.apple.isOn, isTrue);
    expect(SignInMethod.google.isOn, isFalse);
  });

  test('an iPhone is offered email, then Apple', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(SignInMethod.offered, [SignInMethod.email, SignInMethod.apple]);
    expect(container.read(signInMethodsProvider), [
      SignInMethod.email,
      SignInMethod.apple,
    ]);
  });

  test('an Android phone is offered email alone: no Apple', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(SignInMethod.offered, [SignInMethod.email]);
    expect(container.read(signInMethodsProvider), [SignInMethod.email]);
    expect(SignInMethod.apple.isOfferedOn(TargetPlatform.android), isFalse);
    expect(SignInMethod.apple.isOfferedOn(TargetPlatform.iOS), isTrue);
  });
}
