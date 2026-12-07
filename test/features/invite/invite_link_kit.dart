// What the invite link screen tests share: the screen at /invite/<code>
// on its own router, with who is signed in, their setup stage and group,
// the invite and the pending invite all stand-ins, and stub screens for
// where its buttons go.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/links/link_providers.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/joined_group_ids.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/invite/invite_link_screen.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/invite_providers.dart';
import 'package:rounds/features/invite/invite_repository.dart';
import 'package:rounds/features/invite/invite_sheet_terms.dart';
import 'package:rounds/features/invite/pending_invite.dart';
import 'package:rounds/features/invite/seen_invite.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/fake_apple_sign_in.dart';
import '../../support/memory_invite_store.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_time_zone.dart';

const code = 'K7Q2XM';
const usualsId = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const otherId = '5b1f7c1e-2a8d-4c3b-9e0f-6a7b8c9d0e1f';
const taylor = SignedInPerson(id: '00000000-0000-4000-8000-000000000007');

/// The Usuals, as MvpInvite draws it: Jordan invited you, eight friends,
/// Friendsgiving next, more than a week after `testToday`.
InviteLive usualsInvite({InviteNextEvent? plan, bool noPlan = false}) =>
    InviteLive(
      groupId: usualsId,
      groupName: 'The Usuals',
      inviterName: 'Jordan',
      memberCount: 8,
      faces: const [
        InviteFace(firstName: 'Jordan'),
        InviteFace(firstName: 'Priya'),
        InviteFace(firstName: 'Sam'),
      ],
      nextEvent: noPlan
          ? null
          : plan ??
                InviteNextEvent(
                  title: 'Friendsgiving',
                  // Sat, Dec 12 at 5 PM in the test's Central zone.
                  startsAt: DateTime.utc(2026, 12, 12, 23),
                  startsOn: null,
                  place: 'Jordan’s',
                ),
    );

/// Answers each look-up with [answer], or waits on [held] when set.
class FakeInviteRepository implements InviteRepository {
  FakeInviteRepository(this.answer);

  FutureOr<InvitePreview> Function() answer;
  Completer<InvitePreview>? held;
  int asked = 0;

  @override
  Future<InvitePreview> preview(String code) async {
    asked++;
    final wait = held;
    if (wait != null) return wait.future;
    return answer();
  }
}

/// Remembers the codes Join kept.
class FakePendingInvite extends PendingInvite {
  final kept = <String>[];

  @override
  String? build() => null;

  @override
  Future<void> set(String code) async {
    kept.add(code);
    state = code;
  }

  @override
  Future<void> clear() async => state = null;
}

/// The screen and its stand-ins.
class InviteWorld {
  InviteWorld({
    InvitePreview? preview,
    this.person,
    this.stage = SetupStage.signedOut,
    this.groupId,
    List<String>? groupIds,
    this.terms,
  }) : groupIds = groupIds ?? [?groupId],
       invites = FakeInviteRepository(() => preview ?? usualsInvite());

  final FakeInviteRepository invites;
  final SignedInPerson? person;
  final SetupStage stage;
  final String? groupId;

  /// Every group they are in, the selected one included (Sprint 16).
  final List<String> groupIds;
  final Uri? terms;
  final pending = FakePendingInvite();

  /// The last live invite opened on this phone (decision 16).
  final seen = MemoryInviteStore();
  final links = FakeLinkOpener();

  /// Taylor's own group, for the member layouts.
  CrewGroup crewOf(String id) => CrewGroup(
    id: id,
    name: id == usualsId ? 'The Usuals' : 'Book Club',
    ownerId: taylor.id,
    members: const [],
  );

  late final GoRouter router = GoRouter(
    initialLocation: '/invite/$code',
    routes: [
      GoRoute(
        path: '/invite/:code',
        builder: (context, state) =>
            InviteLinkScreen(code: state.pathParameters['code']!),
        routes: [
          GoRoute(
            path: AppRoutes.inviteEmailSegment,
            builder: (context, state) => const _Stub('email'),
          ),
        ],
      ),
      for (final (path, name) in [
        (AppRoutes.home, 'home'),
        (AppRoutes.join, 'join'),
        (AppRoutes.signIn, 'sign in'),
      ])
        GoRoute(path: path, builder: (context, state) => _Stub(name)),
    ],
  );

  /// The screen on top: a push leaves the configuration's `uri` underneath.
  String get location =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;
}

/// Where a button went, told apart by [name] in its key.
class _Stub extends StatelessWidget {
  const _Stub(this.name);

  final String name;

  @override
  Widget build(BuildContext context) =>
      Scaffold(key: ValueKey('stub $name'), body: const SizedBox.shrink());
}

/// Pumps [world]'s invite screen on [phone] at [textScale].
Future<void> pumpInvite(
  WidgetTester tester,
  InviteWorld world, {
  Phone phone = everydayPhone,
  double textScale = 1,
  bool settle = true,
}) async {
  usePhone(tester, phone);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        inviteRepositoryProvider.overrideWithValue(world.invites),
        pendingInviteProvider.overrideWith(() => world.pending),
        currentPersonProvider.overrideWithValue(world.person),
        setupStageProvider.overrideWithValue(world.stage),
        currentGroupIdProvider.overrideWithValue(world.groupId),
        joinedGroupIdsProvider.overrideWithValue(world.groupIds),
        crewGroupProvider.overrideWith((ref, id) async => world.crewOf(id)),
        clockProvider.overrideWithValue(FakeClock(testToday)),
        phoneTimeZoneProvider.overrideWithValue(FakeTimeZone.central),
        linkOpenerProvider.overrideWithValue(world.links),
        inviteTermsPageProvider.overrideWithValue(world.terms),
        appleSignInProvider.overrideWithValue(FakeAppleSignIn()),
        seenInviteStoreProvider.overrideWithValue(world.seen),
        seenInviteAtStartProvider.overrideWithValue(world.seen.code),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: page!,
        ),
        routerConfig: world.router,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}
