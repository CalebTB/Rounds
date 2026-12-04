import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/auth_redirect.dart';

void main() {
  const everywhere = ['/home', '/events', '/crew', '/profile', '/join'];
  const beforeSignIn = [
    AppRoutes.welcome,
    AppRoutes.signIn,
    AppRoutes.logIn,
    AppRoutes.signInCode,
    AppRoutes.logInCode,
    AppRoutes.signInAs,
  ];

  String? go(
    SessionState session, {
    required String at,
    bool signInAsOffered = true,
    bool landing = false,
  }) => authRedirect(
    session: session,
    location: at,
    homePath: '/home',
    signInAsOffered: signInAsOffered,
    landing: landing,
  );

  test('signed out, every place leads to Welcome', () {
    for (final at in [...everywhere, AppRoutes.signedOut]) {
      expect(go(SessionState.signedOut, at: at), AppRoutes.welcome, reason: at);
    }
  });

  test('signed out, Welcome and what is pushed over it stay', () {
    for (final at in beforeSignIn) {
      expect(go(SessionState.signedOut, at: at), isNull, reason: at);
    }
  });

  test('as a release build has it, Sign in as leads to Welcome', () {
    expect(
      go(
        SessionState.signedOut,
        at: AppRoutes.signInAs,
        signInAsOffered: false,
      ),
      AppRoutes.welcome,
    );
    expect(
      go(SessionState.signedOut, at: AppRoutes.signIn, signInAsOffered: false),
      isNull,
    );
  });

  test('lapsed, every place leads to the signed-out screen, which stays', () {
    for (final at in [...everywhere, ...beforeSignIn]) {
      expect(go(SessionState.lapsed, at: at), AppRoutes.signedOut, reason: at);
    }
    expect(go(SessionState.lapsed, at: AppRoutes.signedOut), isNull);
  });

  test('signed in, the places before sign-in lead home and the rest stay', () {
    for (final at in [...beforeSignIn, AppRoutes.signedOut]) {
      expect(go(SessionState.signedIn, at: at), '/home', reason: at);
    }
    for (final at in everywhere) {
      expect(go(SessionState.signedIn, at: at), isNull, reason: at);
    }
  });

  test('signed in while the sign-in lands, Check your email stays', () {
    expect(
      go(SessionState.signedIn, at: AppRoutes.signInCode, landing: true),
      isNull,
    );
    expect(go(SessionState.signedIn, at: '/home', landing: true), isNull);
  });

  group('invite links (Sprint 13)', () {
    final link = AppRoutes.inviteLink('K7M2QX');
    final signIns = [
      AppRoutes.inviteLinkEmail('K7M2QX'),
      AppRoutes.inviteLinkCode('K7M2QX'),
    ];

    test('signed out, the link and its sign-in screens stay', () {
      for (final at in [link, ...signIns]) {
        expect(go(SessionState.signedOut, at: at), isNull, reason: at);
      }
    });

    test('signed in, the link stays and its sign-in screens lead home', () {
      expect(go(SessionState.signedIn, at: link), isNull);
      for (final at in signIns) {
        expect(go(SessionState.signedIn, at: at), '/home', reason: at);
      }
    });

    test('signed in while the sign-in lands, its Check your email stays', () {
      expect(
        go(SessionState.signedIn, at: signIns.last, landing: true),
        isNull,
      );
    });

    test('lapsed, the link and its sign-in screens lead to signed out', () {
      for (final at in [link, ...signIns]) {
        expect(go(SessionState.lapsed, at: at), AppRoutes.signedOut);
      }
    });

    test('its sign-in screens are before sign-in, the link is not', () {
      expect(AppRoutes.beforeSignIn(link), isFalse);
      for (final at in signIns) {
        expect(AppRoutes.beforeSignIn(at), isTrue, reason: at);
      }
    });
  });
}
