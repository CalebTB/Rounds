import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/auth_redirect.dart';

void main() {
  String? go({required bool signedIn, required String at}) => authRedirect(
    signedIn: signedIn,
    location: at,
    signInPath: '/sign-in',
    homePath: '/home',
  );

  test('signed out, every place leads to sign-in', () {
    expect(go(signedIn: false, at: '/home'), '/sign-in');
    expect(go(signedIn: false, at: '/crew'), '/sign-in');
    expect(go(signedIn: false, at: '/sign-in'), isNull);
  });

  test('signed in, sign-in leads home and everything else stays', () {
    expect(go(signedIn: true, at: '/sign-in'), '/home');
    expect(go(signedIn: true, at: '/events'), isNull);
  });
}
