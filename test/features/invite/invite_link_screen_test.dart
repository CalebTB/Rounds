// The invite link screen (MvpInvite, MvpInviteSheet, MvpInviteExpired,
// MvpInviteMember): which of them shows for whom, what Join does, and
// where each button goes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/invite/invite_preview.dart';
import 'package:rounds/features/invite/invite_repository.dart';

import '../../support/app_harness.dart';
import 'invite_link_kit.dart';

void main() {
  final goToApp = strings.invitePreviewGoToApp(AppConfig.appName);

  group('signed out, a live code', () {
    testWidgets('shows the group, its faces, the next plan and Join', (
      tester,
    ) async {
      await pumpInvite(tester, InviteWorld());
      expect(find.text('Jordan invited you to'), findsOneWidget);
      expect(find.text('The Usuals'), findsOneWidget);
      expect(find.text('8 friends are already here'), findsOneWidget);
      expect(find.text('UP NEXT'), findsOneWidget);
      expect(find.text('Friendsgiving'), findsOneWidget);
      expect(find.text('Sat · 5 PM · Jordan’s'), findsOneWidget);
      expect(find.text('Join The Usuals'), findsOneWidget);
      expect(find.text(strings.invitePreviewAccountFirst), findsOneWidget);
    });

    testWidgets('a plan with a day and no time leaves the time out', (
      tester,
    ) async {
      final plan = InviteNextEvent(
        title: 'Cabin weekend',
        startsAt: null,
        startsOn: DateTime.utc(2026, 12, 12),
        place: null,
      );
      await pumpInvite(tester, InviteWorld(preview: usualsInvite(plan: plan)));
      expect(find.text('Cabin weekend'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
    });

    testWidgets('no plan, no Up next', (tester) async {
      await pumpInvite(
        tester,
        InviteWorld(preview: usualsInvite(noPlan: true)),
      );
      expect(find.text('UP NEXT'), findsNothing);
      expect(find.text('Join The Usuals'), findsOneWidget);
    });

    testWidgets('Join keeps the code and opens Make your account', (
      tester,
    ) async {
      final world = InviteWorld();
      await pumpInvite(tester, world);
      await tester.tap(find.text('Join The Usuals'));
      await tester.pumpAndSettle();
      expect(world.pending.kept, [code]);
      expect(find.text('Make your account'), findsOneWidget);
      expect(find.text('Then you’re in The Usuals.'), findsOneWidget);
      expect(find.text('Continue with email'), findsOneWidget);
      // No terms page yet, so no terms line.
      expect(find.textContaining('By continuing'), findsNothing);
    });

    testWidgets('Continue with email closes the sheet and pushes the email '
        'screen', (tester) async {
      final world = InviteWorld();
      await pumpInvite(tester, world);
      await tester.tap(find.text('Join The Usuals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue with email'));
      await tester.pumpAndSettle();
      expect(world.location, '/invite/$code/email');
      expect(find.text('Make your account'), findsNothing);
      // Back is the invite, not the sheet.
      world.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Join The Usuals'), findsOneWidget);
      expect(find.text('Make your account'), findsNothing);
    });

    testWidgets('with a terms page, the terms line opens it', (tester) async {
      final page = Uri.parse('https://rounds.example/terms');
      final world = InviteWorld(terms: page);
      await pumpInvite(tester, world);
      await tester.tap(find.text('Join The Usuals'));
      await tester.pumpAndSettle();
      final line = find.textContaining('By continuing you agree to the');
      expect(line, findsOneWidget);
      await tester.tap(line);
      expect(world.links.opened, [page]);
    });
  });

  for (final stage in [SetupStage.needsProfile, SetupStage.needsGroup]) {
    testWidgets(
      'signed in with stage ${stage.name}, Join only keeps the code',
      (tester) async {
        final world = InviteWorld(person: taylor, stage: stage);
        await pumpInvite(tester, world);
        expect(find.text(strings.invitePreviewAccountFirst), findsNothing);
        await tester.tap(find.text('Join The Usuals'));
        await tester.pumpAndSettle();
        expect(world.pending.kept, [code]);
        expect(find.text('Make your account'), findsNothing);
      },
    );
  }

  group('already in a group', () {
    testWidgets('this one: already a member, Open goes home', (tester) async {
      final world = InviteWorld(
        person: taylor,
        stage: SetupStage.ready,
        groupId: usualsId,
      );
      await pumpInvite(tester, world);
      expect(find.text('You’re already in The Usuals'), findsOneWidget);
      expect(find.text(strings.invitePreviewMemberMessage), findsOneWidget);
      expect(find.text('Join The Usuals'), findsNothing);
      await tester.tap(find.text('Open The Usuals'));
      await tester.pumpAndSettle();
      expect(world.location, '/home');
    });

    testWidgets('one of theirs, not selected: already a member, Open goes '
        'home', (tester) async {
      final world = InviteWorld(
        person: taylor,
        stage: SetupStage.ready,
        groupId: otherId,
        groupIds: [otherId, usualsId],
      );
      await pumpInvite(tester, world);
      expect(find.text('You’re already in The Usuals'), findsOneWidget);
      expect(find.text('Join The Usuals'), findsNothing);
      await tester.tap(find.text('Open The Usuals'));
      await tester.pumpAndSettle();
      expect(world.location, '/home');
    });

    testWidgets('another one: Join it, staying in their own (V2InviteJoin)', (
      tester,
    ) async {
      final world = InviteWorld(
        person: taylor,
        stage: SetupStage.ready,
        groupId: otherId,
      );
      await pumpInvite(tester, world);
      expect(find.text('Join The Usuals?'), findsOneWidget);
      expect(
        find.text(strings.inviteJoinMessage('Jordan', 8, 'Book Club')),
        findsOneWidget,
      );
      expect(find.text('Join The Usuals'), findsOneWidget);
      expect(find.text('You’re already in Book Club'), findsNothing);
      await tester.tap(find.text(strings.inviteJoinNotNow));
      await tester.pumpAndSettle();
      expect(world.location, '/home');
    });
  });

  group('expired', () {
    testWidgets('signed out: ask Jordan, Enter a code goes to sign-in', (
      tester,
    ) async {
      final world = InviteWorld(
        preview: const InviteExpired(inviterName: 'Jordan'),
      );
      await pumpInvite(tester, world);
      expect(find.text('This invite has expired'), findsOneWidget);
      expect(
        find.text(
          'Ask Jordan for a new link. If you have a code instead, you can '
          'type it in.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Enter a code'));
      await tester.pumpAndSettle();
      expect(world.location, '/welcome/email');
    });

    testWidgets('Go to the app goes home', (tester) async {
      final world = InviteWorld(
        preview: const InviteExpired(inviterName: 'Jordan'),
      );
      await pumpInvite(tester, world);
      await tester.tap(find.text(goToApp));
      await tester.pumpAndSettle();
      expect(world.location, '/home');
    });

    testWidgets('an unknown code, signed in with no group: nameless, Enter a '
        'code goes to Join', (tester) async {
      final world = InviteWorld(
        preview: const InviteUnknown(),
        person: taylor,
        stage: SetupStage.needsGroup,
      );
      await pumpInvite(tester, world);
      expect(find.text('This invite has expired'), findsOneWidget);
      expect(find.text(strings.invitePreviewExpiredAskNoName), findsOneWidget);
      await tester.tap(find.text('Enter a code'));
      await tester.pumpAndSettle();
      expect(world.location, '/join');
    });

    testWidgets('someone in a group gets no Enter a code', (tester) async {
      final world = InviteWorld(
        preview: const InviteExpired(inviterName: 'Jordan'),
        person: taylor,
        stage: SetupStage.ready,
        groupId: otherId,
      );
      await pumpInvite(tester, world);
      expect(find.text('Ask Jordan for a new link.'), findsOneWidget);
      expect(find.text('Enter a code'), findsNothing);
      expect(find.text(goToApp), findsOneWidget);
    });
  });

  group('loading', () {
    testWidgets('waits quietly, then shows the invite', (tester) async {
      final world = InviteWorld();
      world.invites.held = Completer();
      await pumpInvite(tester, world, settle: false);
      await tester.pump(LoadingTiming.quietFor);
      expect(find.byType(CirclesLoader), findsOneWidget);
      expect(find.text('Join The Usuals'), findsNothing);
      world.invites.held!.complete(usualsInvite());
      await tester.pumpAndSettle();
      expect(find.text('Join The Usuals'), findsOneWidget);
    });

    testWidgets('waits while setup is checking', (tester) async {
      await pumpInvite(
        tester,
        InviteWorld(person: taylor, stage: SetupStage.checking),
        settle: false,
      );
      await tester.pump(LoadingTiming.quietFor);
      await tester.pump();
      expect(find.byType(CirclesLoader), findsOneWidget);
      expect(find.text('Join The Usuals'), findsNothing);
    });

    testWidgets('a failed look-up has Try again, which asks again', (
      tester,
    ) async {
      final world = InviteWorld();
      world.invites.answer = () =>
          throw const InviteFailure(InviteProblem.unreachable);
      await pumpInvite(tester, world);
      expect(find.text(strings.invitePreviewLoadFailedTitle), findsOneWidget);
      world.invites.answer = usualsInvite;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(world.invites.asked, 2);
      expect(find.text('Join The Usuals'), findsOneWidget);
    });

    testWidgets('too many tries says so in its own words', (tester) async {
      final world = InviteWorld();
      world.invites.answer = () =>
          throw const InviteFailure(InviteProblem.tooManyTries);
      await pumpInvite(tester, world);
      expect(find.text(strings.invitePreviewTooManyTitle), findsOneWidget);
      expect(find.text(strings.invitePreviewTooManyMessage), findsOneWidget);
      expect(find.text(strings.invitePreviewLoadFailedTitle), findsNothing);
    });
  });
}
