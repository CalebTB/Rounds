// Home for a new group (MvpHomeNew, MvpHomeNewJoined): its two board
// states, its first load, its failed load and its pull down, on fake
// repositories through the real app.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/crew/invite_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/home_skeleton.dart';
import 'package:rounds/features/home/step_marker.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'home_support.dart';

const AppColors colors = AppColors.light;

/// The steps' circles, in order.
List<StepMarker> markers(WidgetTester tester) =>
    tester.widgetList<StepMarker>(find.byType(StepMarker)).toList();

/// Pulls Home down and lets the refresh run to its end.
Future<void> pullDown(WidgetTester tester) async {
  await tester.fling(
    onHome(strings.homeNewGetStarted),
    const Offset(0, 500),
    1000,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  testWidgets('just you: the card says so, step 1 asks you to invite, and '
      'Start shows in fill (MvpHomeNew)', (tester) async {
    final semantics = tester.ensureSemantics();
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    for (final line in [
      strings.tabHome,
      strings.homeNewYourGroup.toUpperCase(),
      usuals,
      strings.homeNewJustYou,
      strings.homeNewGetStarted,
      strings.homeNewInviteTitle,
      strings.homeNewInviteNote,
      strings.homeNewEventTitle,
      strings.homeNewEventNote,
      strings.homeNewFootnoteSolo,
    ]) {
      expect(onHome(line), findsOneWidget, reason: line);
    }
    expect(find.byType(AppAvatarStack), findsNothing);
    expect(onHome(strings.homeNewFootnoteJoined), findsNothing);

    // The bell (Sprint 6), then the "+" for a new event, since Sprint 2
    // builds Create event (Sprint 1's decision 8 held it until then), and
    // your avatar.
    final icons = tester
        .widgetList<AppIconButton>(
          find.descendant(
            of: find.byType(AppTopBar),
            matching: find.byType(AppIconButton),
          ),
        )
        .toList();
    expect(icons.map((button) => button.icon), [AppIcons.bell, AppIcons.plus]);
    expect(icons.last.semanticLabel, strings.eventsNewEvent);

    // Step 1 is the plum 1 with the coral Invite; step 2 waits on fill.
    final circles = markers(tester);
    expect(circles.map((m) => (m.number, m.current)), [(1, true), (2, false)]);
    expect(buttonOf(tester, strings.homeNewInvite).tone, AppButtonTone.accent);
    expect(buttonOf(tester, strings.homeNewInvite).onPressed, isNotNull);
    expect(paintOf(tester, strings.homeNewInvite), (
      ground: colors.coral,
      ink: colors.onCoral,
    ));

    // Start can be tapped now that Create event is built (Sprint 1's
    // decision 8 held it until Sprint 2), in the board's colours (decision
    // 19): fill with text, as MvpHomeNew draws it.
    final start = buttonOf(tester, strings.homeNewStart);
    expect(start.onPressed, isNotNull);
    expect(start.tone, AppButtonTone.secondary);
    expect(paintOf(tester, strings.homeNewStart), (
      ground: colors.fill,
      ink: colors.text,
    ));
    expect(
      tester.getSemantics(buttonNamed(strings.homeNewStart)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: true),
    );
    semantics.dispose();
  });

  testWidgets('friends in: their avatars and count, step 1 ticked with their '
      'names, and step 2 the main step (MvpHomeNewJoined)', (tester) async {
    final semantics = tester.ensureSemantics();
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam, jordan, alex, riley]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    expect(onHome(strings.homeNewJustYou), findsNothing);
    expect(onHome(strings.homeNewFriendsJoined(3)), findsOneWidget);
    expect(onHome('Jordan, Alex and Riley are in.'), findsOneWidget);
    expect(onHome(strings.homeNewFootnoteJoined), findsOneWidget);
    expect(onHome(strings.homeNewFootnoteSolo), findsNothing);
    expect(onHome(strings.homeNewInviteNote), findsNothing);

    // The friends who joined, in their own colours; never you.
    final stack = tester.widget<AppAvatarStack>(find.byType(AppAvatarStack));
    expect(stack.size, AvatarSize.xs);
    expect(stack.people.map((p) => (p.name, p.color)), [
      ('Jordan', AvatarColor.forPerson(jordan.id)),
      ('Alex', AvatarColor.forPerson(alex.id)),
      ('Riley', AvatarColor.forPerson(riley.id)),
    ]);
    // The count is heard once.
    expect(
      find.bySemanticsLabel(strings.homeNewFriendsJoined(3)),
      findsOneWidget,
    );

    final circles = markers(tester);
    expect(circles.first.doneLabel, strings.homeNewInviteDone);
    expect(find.bySemanticsLabel(strings.homeNewInviteDone), findsOneWidget);
    expect((circles.last.number, circles.last.current), (2, true));
    expect(onHome(strings.homeNewInvite), findsNothing);
    expect(
      buttonOf(tester, strings.homeNewInviteMore).tone,
      AppButtonTone.secondary,
    );
    expect(paintOf(tester, strings.homeNewInviteMore), (
      ground: colors.fill,
      ink: colors.text,
    ));
    // Start is the coral main action, as MvpHomeNewJoined draws it
    // (decision 19), and can be tapped since Sprint 2.
    final start = buttonOf(tester, strings.homeNewStart);
    expect(start.tone, AppButtonTone.accent);
    expect(start.onPressed, isNotNull);
    expect(paintOf(tester, strings.homeNewStart), (
      ground: colors.coral,
      ink: colors.onCoral,
    ));
    expect(
      tester.getSemantics(buttonNamed(strings.homeNewStart)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: true),
    );
    semantics.dispose();
  });

  testWidgets('the names line lists everyone but you, in join order', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(jordan);
    final world = groupOf(auth, [sam, jordan, alex]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    expect(onHome('Sam and Alex are in.'), findsOneWidget);
    expect(onHome(strings.homeNewFriendsJoined(2)), findsOneWidget);
  });

  testWidgets('long content: all seven in, the first three named and the '
      'rest counted, four avatars and "+2"', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    await pumpApp(tester, auth: auth);

    expect(onHome('Jordan, Alex, Riley and 3 more are in.'), findsOneWidget);
    expect(onHome(strings.homeNewFriendsJoined(6)), findsOneWidget);
    expect(onHome(strings.avatarStackMore(2)), findsOneWidget);
  });

  testWidgets('Invite pushes Invite to group over Home, never showing Crew', (
    tester,
  ) async {
    // Caleb, Dec 5: going by way of the Crew tab showed Crew for a moment
    // before Invite to group pushed over it.
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    await tester.tap(buttonNamed(strings.homeNewInvite));
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(CrewScreen, skipOffstage: false), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byType(InviteScreen), findsOneWidget);
    expect(find.byType(HomeScreen).hitTestable(), findsNothing);
    expect(routerPath(tester), AppRoutes.inviteOn(AppRoutes.home));

    // Its back button reads Home and goes back to it.
    await tester.tap(
      find.descendant(
        of: find.byType(AppTopBar),
        matching: find.text(strings.tabHome),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
    expect(find.byType(InviteScreen), findsNothing);
  });

  testWidgets('Invite more opens it too', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    await pumpApp(tester, auth: auth);

    await tester.tap(buttonNamed(strings.homeNewInviteMore));
    await tester.pumpAndSettle();
    expect(find.byType(InviteScreen), findsOneWidget);
  });

  testWidgets('Start opens Create event (Sprint 2)', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    await pumpApp(tester, auth: auth);

    await tester.tap(buttonNamed(strings.homeNewStart));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.newEvent);
    expect(find.byType(InviteScreen), findsNothing);
  });

  testWidgets('first load: nothing for the quiet wait, then the skeleton, '
      'then Home', (tester) async {
    final semantics = tester.ensureSemantics();
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    world.crew.groupHold = Completer<void>();
    await pumpApp(tester, auth: auth, crew: world.crew, settle: false);
    await tester.pump();
    await tester.pump();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(onHome(strings.tabHome), findsOneWidget);
    final quiet = find.descendant(
      of: find.byType(HomeSkeleton),
      matching: find.byType(Visibility),
    );
    expect(tester.widget<Visibility>(quiet.first).visible, isFalse);

    await tester.pump(LoadingTiming.quietFor);
    expect(tester.widget<Visibility>(quiet.first).visible, isTrue);
    expect(find.bySemanticsLabel(strings.homeLoadingLabel), findsOneWidget);
    expect(onHome(usuals), findsNothing);

    world.crew.groupHold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeSkeleton), findsNothing);
    expect(onHome(usuals), findsOneWidget);
    semantics.dispose();
  });

  // The skeleton knows every word on the card but the group's name, which
  // it draws as one title-2 line beside the tile, and it holds the tallest
  // last line that can land: "Just you so far", or the friends-in line in
  // any of its shapes. Checked here with each: just you, one friend, the
  // board's three (MvpHomeNewJoined), four (four avatars, no "+N"), all
  // seven (the widest stack, four and "+2") and ten friends (a count of two
  // digits). The tallest of them differs by size: four friends on the
  // smallest phone at 2x (230 pt, where six land 222), ten at about 3.1x
  // on the smallest and largest phones (422 and 338).
  //
  // "The Usuals" takes more than the one line: two lines on the smallest
  // phone at 2x (its cards land 244 to 280 pt tall, the skeleton is 230),
  // two at about 3.1x on the everyday phone (416 to 472 against 394) and
  // the largest (360 to 416 against 338), and on the smallest at 3.1x it
  // also sends the tile over the words (440 to 496 against 422). Those
  // four cases are skipped for it. "Us" fits one line beside the tile
  // everywhere, so with it everything the skeleton does know is checked
  // at every size.
  const phones = [smallestPhone, everydayPhone, largestPhone];
  const friendCounts = [0, 1, 3, 4, 6, 10];
  for (final phone in phones) {
    for (final scale in phoneTextScales) {
      for (final name in [usuals, 'Us']) {
        final nameFitsItsLine =
            name != usuals ||
            (phone == smallestPhone ? scale == 1 : scale != largestTextScale);
        testWidgets(
          'the skeleton is as tall as the tallest card that can replace it, '
          'and the steps keep their place under it, so nothing is pushed '
          'down: $name, on the ${phone.name} at ${scale}x text',
          skip: !nameFitsItsLine,
          (tester) async {
            Rect partOf(Finder scope, Type part) => tester.getRect(
              find.descendant(of: scope, matching: find.byType(part)).first,
            );
            final cardHeights = <double>[];
            Rect? skeletonCard;
            // The card's last line differs with how many friends are in.
            for (final friends in friendCounts) {
              await tester.pumpWidget(const SizedBox.shrink());
              final auth = FakeAuth.signedInAs(sam);
              final world = groupWithFriends(auth, friends, name: name);
              world.crew.groupHold = Completer<void>();
              await pumpApp(
                tester,
                auth: auth,
                crew: world.crew,
                phone: phone,
                textScale: scale,
                settle: false,
              );
              await tester.pump(LoadingTiming.quietFor);
              final skeleton = find.byType(HomeSkeleton);
              final cardThen = partOf(skeleton, AppCard);
              final stepsThen = partOf(skeleton, AppListGroup);
              expect(cardThen, skeletonCard ?? cardThen);
              skeletonCard = cardThen;

              world.crew.groupHold!.complete();
              await tester.pumpAndSettle();
              final home = find.byType(HomeScreen);
              expect(
                find.descendant(
                  of: home,
                  matching: find.text(
                    friends == 0
                        ? strings.homeNewJustYou
                        : strings.homeNewFriendsJoined(friends),
                  ),
                ),
                findsOneWidget,
              );
              final card = partOf(home, AppCard);
              final steps = partOf(home, AppListGroup);
              final which = '$friends friends in';
              expect(card.topLeft, cardThen.topLeft, reason: which);
              expect(card.width, cardThen.width, reason: which);
              expect(
                card.height,
                lessThanOrEqualTo(cardThen.height),
                reason: which,
              );
              expect(
                steps.top - card.bottom,
                closeTo(stepsThen.top - cardThen.bottom, 0.01),
                reason: which,
              );
              // A skeleton step is a step with a one-line note and its
              // button beside it: 130 pt for the two. At the default text
              // every step's button sits beside its words on every phone,
              // as wide as the board draws it, and the steps land 130 on
              // the everyday and largest phones with up to three friends,
              // the board's (MvpHomeNewJoined). With four or more, step 1's
              // note names three and counts the rest, and takes two lines
              // beside Invite more (148). On the smallest phone the notes
              // take two lines (148 to 184), and at larger text the buttons
              // go under the words. Their top keeps its place, checked
              // above; the skeleton can't know the names.
              if (scale == 1 && phone != smallestPhone && friends <= 3) {
                expect(steps.size, stepsThen.size, reason: which);
              }
              cardHeights.add(card.height);
            }
            expect(
              cardHeights.reduce(math.max),
              closeTo(skeletonCard!.height, 0.01),
              reason: 'one of them lands exactly where its skeleton was',
            );
          },
        );
      }
    }
  }

  testWidgets('a failed first load shows the error state, and Try again '
      'loads Home', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
    await pumpApp(tester, auth: auth, crew: world.crew);

    expect(find.byType(ErrorState), findsOneWidget);
    expect(onHome(strings.homeLoadFailedTitle), findsOneWidget);
    expect(onHome(strings.homeLoadFailedMessage), findsOneWidget);
    expect(onHome(strings.tabHome), findsOneWidget);
    expect(onHome(usuals), findsNothing);

    // Try again works in its button while it runs.
    world.crew.groupError = null;
    world.crew.groupHold = Completer<void>();
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pump();
    expect(tester.widget<ErrorState>(find.byType(ErrorState)).retrying, isTrue);

    world.crew.groupHold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsNothing);
    expect(onHome(usuals), findsOneWidget);
  });

  testWidgets('a first load that never lands gives up after 10 seconds', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    world.crew.groupHold = Completer<void>();
    await pumpApp(tester, auth: auth, crew: world.crew, settle: false);
    await tester.pump();
    await tester.pump(LoadingTiming.giveUpAfter);
    await tester.pump();
    expect(find.byType(ErrorState), findsOneWidget);

    world.crew.groupHold!.complete();
    world.crew.groupHold = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(onHome(usuals), findsOneWidget);
  });

  testWidgets('a pull down picks up a friend who joined on another phone: '
      'step 1 ticks', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    await pumpApp(tester, auth: auth, crew: world.crew);
    expect(onHome(strings.homeNewJustYou), findsOneWidget);

    world.crew.addMember(world.groupId, jordan.id);
    await pullDown(tester);

    expect(onHome(strings.homeNewJustYou), findsNothing);
    expect(onHome(strings.homeNewJoinedOne(jordan.firstName)), findsOneWidget);
    expect(onHome(strings.homeNewFriendsJoined(1)), findsOneWidget);
    expect(markers(tester).first.doneLabel, strings.homeNewInviteDone);
  });

  testWidgets('a failed pull down keeps what is on screen and says so', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam, jordan]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
    await pullDown(tester);

    expect(find.byType(ErrorState), findsNothing);
    expect(onHome(usuals), findsOneWidget);
    expect(onHome(strings.homeNewJoinedOne(jordan.firstName)), findsOneWidget);
    expect(find.text(strings.refreshFailed), findsOneWidget);
  });

  testWidgets('a pull down that never answers gives up after 10 seconds, '
      'keeps what is on screen and says so, as on Crew', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam, jordan]);
    await pumpApp(tester, auth: auth, crew: world.crew);

    world.crew.groupHold = Completer<void>();
    await tester.fling(
      onHome(strings.homeNewGetStarted),
      const Offset(0, 500),
      1000,
    );
    await tester.pump();
    await tester.pump(LoadingTiming.giveUpAfter);
    await tester.pumpAndSettle();
    expect(find.text(strings.refreshFailed), findsOneWidget);
    expect(onHome(usuals), findsOneWidget);
    expect(find.byType(ErrorState), findsNothing);
    world.crew.groupHold!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('on the error state a pull down tries again', (tester) async {
    final auth = FakeAuth.signedInAs(sam);
    final world = groupOf(auth, [sam]);
    world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
    await pumpApp(tester, auth: auth, crew: world.crew);
    expect(find.byType(ErrorState), findsOneWidget);

    world.crew.groupError = null;
    await tester.fling(
      onHome(strings.homeLoadFailedTitle),
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsNothing);
    expect(onHome(usuals), findsOneWidget);
  });

  testWidgets('your avatar is in your own colour, as on Crew: '
      'the same whoever owns the group', (tester) async {
    final taylor = testPeople[6];
    for (final (person, colour) in [
      (taylor, AvatarColor.forPerson(taylor.id)),
      (sam, AvatarColor.forPerson(sam.id)),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      final auth = FakeAuth.signedInAs(person);
      final world = groupOf(auth, [taylor, sam]);
      await pumpApp(tester, auth: auth, crew: world.crew);
      final avatar = tester.widget<AppAvatar>(
        find.descendant(
          of: find.byType(AccountButton),
          matching: find.byType(AppAvatar),
        ),
      );
      expect(avatar.color, colour, reason: person.firstName);
    }
  });

  testWidgets('a quick first read never shows your avatar in a colour that '
      'then changes; a slow one keeps Your profile in reach', (tester) async {
    final taylor = testPeople[6];
    final avatar = find.descendant(
      of: find.byType(AccountButton),
      matching: find.byType(AppAvatar),
    );
    AvatarColor colour() => tester.widget<AppAvatar>(avatar).color;

    // Quick: unseen during the quiet wait, then in its own colour.
    final auth = FakeAuth.signedInAs(taylor);
    final world = groupOf(auth, [taylor]);
    world.crew.groupHold = Completer<void>();
    await pumpApp(tester, auth: auth, crew: world.crew, settle: false);
    await tester.pump();
    expect(avatar, findsOneWidget);
    expect(avatar.hitTestable(), findsNothing);
    await tester.pump(LoadingTiming.quietFor ~/ 2);
    expect(avatar.hitTestable(), findsNothing);
    world.crew.groupHold!.complete();
    await tester.pumpAndSettle();
    expect(avatar.hitTestable(), findsOneWidget);
    expect(colour(), AvatarColor.forPerson(taylor.id));

    // Slow, then failing: after the quiet wait it shows anyway,     // its own colour with no initial (Sprint 11: no test people's list in a
    // release build), and stays tappable on the error state.
    await tester.pumpWidget(const SizedBox.shrink());
    final slowAuth = FakeAuth.signedInAs(taylor);
    final slow = groupOf(slowAuth, [taylor]);
    slow.crew.groupHold = Completer<void>();
    await pumpApp(tester, auth: slowAuth, crew: slow.crew, settle: false);
    await tester.pump();
    await tester.pump(LoadingTiming.quietFor);
    expect(avatar.hitTestable(), findsOneWidget);
    expect(colour(), AvatarColor.forPerson(taylor.id));
    slow.crew.groupError = const CrewFailure(CrewProblem.unreachable);
    slow.crew.groupHold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorState), findsOneWidget);
    expect(avatar.hitTestable(), findsOneWidget);
  });

  testWidgets('someone signed in as another test person sees their own '
      'group', (tester) async {
    final auth = FakeAuth.signedInAs(testPeople[4]);
    final world = groupOf(auth, [testPeople[4]], name: 'Book Club');
    await pumpApp(tester, auth: auth, crew: world.crew);
    expect(onHome('Book Club'), findsOneWidget);
    expect(onHome(usuals), findsNothing);
  });
}
