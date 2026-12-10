// The host's Guests tab (Sprint 17; V2OneOffHostGuests, V2GuestRemove):
// the invite link on top with Copy and Share, a new link after asking,
// and a tap on a guest to remove them; never the host. Loading, couldn't
// load and offline.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/guests/guest_link_card.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

/// Lets a toast come in, without waiting it out.
Future<void> toastIn(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(AppDurations.durationFast);
  }
}

void main() {
  const tess = EventPerson(
    kind: EventPersonKind.guest,
    guestId: 'guest-tess',
    displayName: 'Tess',
    isHost: false,
    answer: RsvpResponse.maybe,
    answeredByLink: true,
  );

  Future<OneOffWorld> hosting(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    void Function(OneOffWorld world)? before,
  }) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = world.birthday;
    world.oneOffs.people[world.birthday] = [
      EventPerson(
        kind: EventPersonKind.member,
        userId: sam.id,
        displayName: 'Sam',
        isHost: true,
        answer: RsvpResponse.going,
      ),
      EventPerson(
        kind: EventPersonKind.guest,
        userId: priya.id,
        guestId: 'guest-priya',
        displayName: 'Priya',
        isHost: false,
        answer: RsvpResponse.going,
        plusOnes: 1,
      ),
      tess,
    ];
    before?.call(world);
    await world.pump(tester, phone: phone, textScale: textScale);
    await openTab(tester, strings.oneOffTabGuests);
    return world;
  }

  testWidgets('the host sees the link card with Copy and Share', (
    tester,
  ) async {
    final world = await hosting(tester);
    expect(find.text(strings.guestLinkLabel), findsOneWidget);
    expect(find.text(GuestLinkCard.shown('ABCD2345')), findsOneWidget);
    expect(
      find.text(strings.guestLinkHint(strings.guestLinkNewLink)),
      findsOneWidget,
    );

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.tap(find.text(strings.guestLinkCopy));
    await toastIn(tester);
    expect(copied, EventLinks.build('ABCD2345').toString());
    expect(find.text(strings.guestLinkCopied), findsOneWidget);

    await tester.tap(find.text(strings.guestLinkShare));
    await tester.pumpAndSettle();
    expect(world.share.shared, [
      strings.oneOffShareMessage(
        'Sam’s 30th',
        EventLinks.build('ABCD2345').toString(),
      ),
    ]);
  });

  testWidgets('the card rebuilds with the same Share button, and Share '
      'points from it', (tester) async {
    final world = await hosting(tester);
    Element shareButton() => tester.element(
      find
          .ancestor(
            of: find.text(strings.guestLinkShare),
            matching: find.byType(KeyedSubtree),
          )
          .first,
    );
    final before = shareButton();
    world.online.online = false;
    await tester.pumpAndSettle();
    world.online.online = true;
    await tester.pumpAndSettle();
    expect(shareButton(), same(before));
    final button = find.ancestor(
      of: find.text(strings.guestLinkShare),
      matching: find.byType(AppButton),
    );
    await tester.tap(find.text(strings.guestLinkShare));
    await tester.pumpAndSettle();
    expect(world.share.origins, [tester.getRect(button)]);
  });

  testWidgets('make a new link asks first, then shows the new link', (
    tester,
  ) async {
    await hosting(tester);
    await tester.tap(
      find.text(strings.guestLinkHint(strings.guestLinkNewLink)),
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.guestLinkNewTitle), findsOneWidget);
    await tester.tap(find.text(strings.guestLinkNewConfirm).last);
    await toastIn(tester);
    expect(find.text(GuestLinkCard.shown('WXYZ6789')), findsOneWidget);
    expect(find.text(strings.guestLinkNewMade), findsOneWidget);
  });

  testWidgets('tapping a guest asks, then removes them; the host has no tap', (
    tester,
  ) async {
    final world = await hosting(tester);
    await tester.tap(find.text(strings.guestsYou));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestRemoveTitle('Sam')), findsNothing);

    await tester.ensureVisible(find.text('Tess'));
    await tester.tap(find.text('Tess'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestRemoveTitle('Tess')), findsOneWidget);
    expect(
      find.text(strings.guestRemoveMessage('Tess', 'Sam’s 30th')),
      findsOneWidget,
    );
    await tester.tap(find.text(strings.guestRemoveConfirm('Tess')));
    await toastIn(tester);
    expect(world.oneOffs.removed, ['guest-tess']);
    expect(find.text('Tess'), findsNothing);
    expect(find.text(strings.guestRemoved('Tess')), findsOneWidget);
  });

  testWidgets('a removal that fails says so with Retry', (tester) async {
    final world = await hosting(
      tester,
      before: (world) => world.oneOffs.removeFailure = const OneOffsFailure(
        OneOffsProblem.unreachable,
      ),
    );
    await tester.ensureVisible(find.text('Tess'));
    await tester.tap(find.text('Tess'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.guestRemoveConfirm('Tess')));
    await toastIn(tester);
    expect(find.text(strings.guestRemoveFailed('Tess')), findsOneWidget);
    expect(world.oneOffs.removed, isEmpty);
  });

  testWidgets('offline: the banner, and no Share, new link or removal', (
    tester,
  ) async {
    final world = await hosting(tester);
    world.online.online = false;
    await tester.pumpAndSettle();
    expect(find.textContaining(strings.guestsOfflineDetail), findsWidgets);
    await tester.tap(find.text(strings.guestLinkShare));
    await tester.pumpAndSettle();
    expect(world.share.shared, isEmpty);
    await tester.ensureVisible(find.text('Tess'));
    await tester.tap(find.text('Tess'));
    await tester.pumpAndSettle();
    expect(find.text(strings.guestRemoveTitle('Tess')), findsNothing);
  });

  testWidgets('a list that can\'t load says so, and Try again reads it', (
    tester,
  ) async {
    final world = await hosting(
      tester,
      before: (world) => world.oneOffs.peopleFailure = const OneOffsFailure(
        OneOffsProblem.unreachable,
      ),
    );
    expect(find.text(strings.oneOffGuestsLoadFailedTitle), findsOneWidget);
    world.oneOffs.peopleFailure = null;
    await tester.tap(find.text(strings.errorStateTryAgain).hitTestable());
    await tester.pumpAndSettle();
    expect(find.text(strings.guestLinkLabel), findsOneWidget);
  });

  testWidgets('while the link is read the card waits for it', (tester) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = world.birthday;
    final hold = Completer<void>();
    world.oneOffs.linkHold = hold;
    await world.pump(tester);
    await tester.tap(tabLabelled(strings.oneOffTabGuests));
    // The skeleton pulses: pump past the quiet start instead of settling.
    for (var i = 0; i < 4; i++) {
      await tester.pump(AppDurations.durationBase);
    }
    expect(find.text(strings.guestLinkLabel), findsOneWidget);
    expect(find.text(GuestLinkCard.shown('ABCD2345')), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text(GuestLinkCard.shown('ABCD2345')), findsOneWidget);
    expect(locationOf(tester), AppRoutes.oneOffGuests);
  });

  for (final (phone, scale) in [
    (smallestPhone, largestTextScale),
    (largestPhone, 1.0),
  ]) {
    testWidgets('it holds on a ${phone.name} at text size $scale', (
      tester,
    ) async {
      await hosting(tester, phone: phone, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.text(strings.guestLinkShare), findsOneWidget);
    });
  }
}
