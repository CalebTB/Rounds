// The pass page (V2PlusPass, PassMember, PassGrace, PassEnding, PassLeft
// and Android's): what each person reads of a pass in each of its states,
// what each button opens, and what the page does when it can't load or
// when Rounds+ ends.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';
import 'package:rounds/features/group_theme/group_theme_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';
import 'package:rounds/features/pass_split/pass_split_row.dart';
import 'package:rounds/features/photos/album/photo_album_screen.dart';
import 'package:rounds/features/photos/data/photo_album.dart';
import 'package:rounds/features/plus/manage/test_pass_control.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/pass_page/pass_buyer_card.dart';
import 'package:rounds/features/plus/pass_page/pass_details.dart';
import 'package:rounds/features/plus/pass_page/pass_has.dart';
import 'package:rounds/features/plus/pass_page/pass_screen.dart';
import 'package:rounds/features/plus/pass_page/pass_skeleton.dart';
import 'package:rounds/features/plus/pass_page/pass_title.dart';

import '../../../support/app_harness.dart';
import '../../app_icon/app_icon_kit.dart';
import '../../photos/album/album_test_kit.dart' show albumEvent;
import '../manage/plus_row_kit.dart';

void main() {
  /// The words of the page's title, its card and its rows.
  void expectReads(
    WidgetTester tester, {
    required String chip,
    required List<String> card,
    required List<String> rows,
  }) {
    expect(wordsIn(tester, find.byType(PassTitle)), ['Rounds+', chip]);
    // The face's letter is the avatar's own.
    expect(
      wordsIn(tester, find.byType(PassBuyerCard)).where((w) => w.length > 1),
      card,
    );
    expect(wordsIn(tester, find.byType(PassDetails)), rows);
    expect(tester.takeException(), isNull);
  }

  testWidgets('its buyer: the plan, the day, and Manage, which opens '
      'Apple’s page', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'On',
      card: ['Rounds+ is on you', 'Since Jan 9, 2027. Thanks for this one.'],
      rows: [
        'Plan',
        'Yearly',
        'Renews',
        'Jan 9, 2028',
        'Manage with Apple',
        'Change the plan or turn off renewal.',
      ],
    );
    expect(find.byType(PassSplitRow), findsOneWidget);
    expect(find.text(strings.plusPassOnlyBuyer('Sam')), findsNothing);
    await tapAndSettle(tester, onPass(find.text(strings.plusPassManage)));
    expect(phone.store.managed, 1);
  });

  testWidgets('a monthly plan says so', (tester) async {
    final phone = PlusPhone()
      ..has(passOf(sam, me: sam, plan: PassPlan.monthly));
    await phone.openPass(tester);
    expect(onPass(find.text('Monthly')), findsOneWidget);
  });

  testWidgets('a member: who it is on and the day, no plan and nothing to '
      'change', (tester) async {
    final phone = PlusPhone(me: alex)..has(passOf(sam, me: alex));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'On',
      card: ['Rounds+ is on Sam', 'Since Jan 9, 2027.'],
      rows: ['Renews', 'Jan 9, 2028'],
    );
    expect(find.byType(PassSplitRow), findsNothing);
    expect(
      find.text('Sam pays Apple. Only Sam can change it.'),
      findsOneWidget,
    );
  });

  testWidgets('Apple couldn’t take the payment: its buyer is told, and Fix '
      'it opens Apple’s page', (tester) async {
    final phone = PlusPhone()
      ..has(passOf(sam, me: sam, state: PassState.grace));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'On',
      card: ['Rounds+ is on you', 'Since Jan 9, 2027.'],
      rows: [
        'Plan',
        'Yearly',
        'Stays on until',
        'Jan 9, 2028',
        'Manage with Apple',
        'Change the plan or turn off renewal.',
      ],
    );
    expect(find.text(strings.plusPassGrace), findsOneWidget);
    expect(
      find.text('Rounds+ stays on until Jan 9. Only you see this.'),
      findsOneWidget,
    );
    await tapAndSettle(
      tester,
      find.widgetWithText(AppButton, strings.plusPassFix).first,
    );
    expect(phone.store.managed, 1);
  });

  testWidgets('and nobody else is told a thing about it', (tester) async {
    final phone = PlusPhone(me: alex)
      ..has(passOf(sam, me: alex, state: PassState.grace));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'On',
      card: ['Rounds+ is on Sam', 'Since Jan 9, 2027.'],
      rows: [],
    );
    expect(find.text(strings.plusPassGrace), findsNothing);
    expect(find.textContaining('until'), findsNothing);
  });

  testWidgets('renewal off: the day it ends, and Keep Rounds+', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam, renews: false));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'Ends Jan 9',
      card: ['Rounds+ is on you', 'Since Jan 9, 2027.'],
      rows: [
        'Plan',
        'Yearly',
        'Ends',
        'Jan 9, 2028',
        'Keep Rounds+',
        'Turn renewal back on with Apple.',
      ],
    );
    await tapAndSettle(tester, onPass(find.text(strings.plusPassKeep)));
    expect(phone.store.managed, 1);
  });

  testWidgets('the buyer has left: until when it is paid, and what comes '
      'after', (tester) async {
    final phone = PlusPhone(me: alex)
      ..has(passOf(jordan, me: alex, renews: false, inGroup: false));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'Ends Jan 9',
      card: [
        'Rounds+ is on Jordan',
        'Jordan left the group. It’s paid until Jan 9.',
      ],
      rows: ['Ends', 'Jan 9, 2028'],
    );
    expect(find.text(strings.plusPassAfter), findsOneWidget);
  });

  testWidgets('the buyer’s account is gone: nobody is named', (tester) async {
    final phone = PlusPhone(me: alex)
      ..has(passOf(jordan, me: alex, renews: false, gone: true));
    await phone.openPass(tester);
    expectReads(
      tester,
      chip: 'Ends Jan 9',
      card: ['Rounds+ is on', 'It’s paid until Jan 9.'],
      rows: ['Ends', 'Jan 9, 2028'],
    );
    expect(find.text(strings.plusPassAfter), findsOneWidget);
  });

  group('a phone that can’t buy', () {
    testWidgets('its buyer has no Manage', (tester) async {
      final phone = PlusPhone(canBuy: false)..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      expect(wordsIn(tester, find.byType(PassDetails)), [
        'Plan',
        'Yearly',
        'Renews',
        'Jan 9, 2028',
      ]);
      expect(onPass(find.textContaining('Apple')), findsNothing);
    });

    testWidgets('a failed payment is told with nothing to tap', (tester) async {
      final phone = PlusPhone(canBuy: false)
        ..has(passOf(sam, me: sam, state: PassState.grace));
      await phone.openPass(tester);
      expect(find.text(strings.plusPassGrace), findsOneWidget);
      expect(find.text(strings.plusPassFix), findsNothing);
    });

    testWidgets('a member reads nothing about who pays Apple', (tester) async {
      final phone = PlusPhone(me: alex, canBuy: false)
        ..has(passOf(sam, me: alex));
      await phone.openPass(tester);
      expect(onPass(find.textContaining('Apple')), findsNothing);
    });
  });

  group('what the group has', () {
    /// The titles of its lines, top to bottom.
    List<String> lines(WidgetTester tester) => [
      for (final row in tester.widgetList<AppListRow>(
        find.descendant(
          of: find.byType(PassHas),
          matching: find.byType(AppListRow),
        ),
      ))
        row.title,
    ];

    testWidgets('its lines, with the group’s own numbers', (tester) async {
      final phone = PlusPhone()
        ..hadEvent()
        ..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      expect(
        tester
            .widget<AppListGroup>(
              find.descendant(
                of: find.byType(PassHas),
                matching: find.byType(AppListGroup),
              ),
            )
            .label,
        'What The Usuals has',
      );
      expect(lines(tester), ['Album', 'Theme', 'Chats', 'Search', 'More room']);
      expect(
        find.text(
          'Any emoji, 30 wishlist links, 12 poll choices, 10 days to find a '
          'date.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Album opens the group’s album', (tester) async {
      final phone = PlusPhone()
        ..hadEvent()
        ..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      await tapAndSettle(tester, onPass(find.text(strings.photosAlbumTitle)));
      expect(find.byType(PhotoAlbumScreen), findsOneWidget);
    });

    testWidgets('no Album with no photos and no event over to add some '
        'from', (tester) async {
      final phone = PlusPhone()..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      expect(lines(tester), ['Theme', 'Chats', 'Search', 'More room']);
    });

    testWidgets('Theme says what the group wears and opens the picker, and '
        'back is the pass page', (tester) async {
      final phone = PlusPhone()..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      final theme = onPass(find.widgetWithText(AppListRow, 'Theme'));
      expect(tester.widget<AppListRow>(theme).subtitle, 'Original');
      await tapAndSettle(tester, theme);
      expect(find.byType(GroupThemeScreen), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(GroupThemeScreen),
          matching: topBarText(strings.manageTitle),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GroupThemeScreen), findsNothing);
      expect(find.byType(PassScreen), findsOneWidget);
    });

    testWidgets('a member, who can’t pick one, has no Theme line', (
      tester,
    ) async {
      final phone = PlusPhone(me: alex)..has(passOf(sam, me: alex));
      await phone.openPass(tester);
      expect(lines(tester), ['Chats', 'Search', 'More room']);
    });

    testWidgets('nor where the only one was cancelled', (tester) async {
      final phone = PlusPhone()
        ..hadEvent(cancelled: true)
        ..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      expect(lines(tester), isNot(contains('Album')));
    });

    testWidgets('but there with photos, before any event is over', (
      tester,
    ) async {
      final phone = PlusPhone();
      phone
        ..photos.albums = {
          phone.group: PhotoAlbum([albumEvent('e1', 'Friendsgiving', null, 3)]),
        }
        ..has(passOf(sam, me: sam));
      await phone.openPass(tester);
      expect(find.text('3 photos from 1 event'), findsOneWidget);
    });

    testWidgets('App icon, on a phone that can swap it, opens the picker', (
      tester,
    ) async {
      final phone = PlusPhone()..has(passOf(sam, me: sam));
      await phone.openPass(
        tester,
        overrides: appIconOn(
          FakePhoneAppIcon(),
          FakeAppIconRepository(groups: {phone.group}),
        ),
      );
      await tapAndSettle(tester, onPass(find.text(strings.settingsAppIcon)));
      expect(find.byType(AppIconScreen), findsOneWidget);
    });
  });

  testWidgets('back returns to Group settings', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openPass(tester);
    await tester.tap(onPass(topBarText(strings.manageTitle)));
    await tester.pumpAndSettle();
    expect(find.byType(PassScreen), findsNothing);
    expect(find.byType(ManageScreen), findsOneWidget);
  });

  testWidgets('it changes as the pass does, and closes once Rounds+ ends', (
    tester,
  ) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openPass(tester);
    phone.has(passOf(sam, me: sam, renews: false));
    await tester.pumpAndSettle();
    expect(onPass(find.text('Ends Jan 9')), findsOneWidget);

    phone.has(
      passOf(
        sam,
        me: sam,
        state: PassState.lapsed,
        renews: false,
        until: since,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PassScreen), findsNothing);
    expect(find.byType(ManageScreen), findsOneWidget);
    expect(find.text(strings.plusPassEndedKept), findsOneWidget);
  });

  testWidgets('it can’t load: it says so, and Try again loads it', (
    tester,
  ) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    phone.passes.failure = const PassFailure(PassFailureKind.offline);
    await phone.openPass(tester);
    expect(find.text(strings.plusPassLoadFailedTitle), findsOneWidget);
    expect(find.byType(PassDetails), findsNothing);

    phone.passes.failure = null;
    await tapAndSettle(tester, find.text(strings.errorStateTryAgain));
    expect(find.text(strings.plusPassLoadFailedTitle), findsNothing);
    expect(find.text('Rounds+ is on you'), findsOneWidget);
  });

  testWidgets('its first load shows the skeleton, title and all', (
    tester,
  ) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    final hold = phone.passes.hold = Completer<void>();
    await phone.openManage(tester);
    await tester.tap(plusRow());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(PassSkeleton), findsOneWidget);
    expect(onPass(find.text('Rounds+')), findsOneWidget);

    phone.passes.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(PassSkeleton), findsNothing);
    expect(find.text('Rounds+ is on you'), findsOneWidget);
  });

  testWidgets('pulling down reads the pass again', (tester) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openPass(tester);
    phone.passes.reads.clear();
    await tester.fling(find.byType(PassTitle), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(phone.passes.reads, contains(phone.group));
  });

  testWidgets('Test pass isn’t there unless the build offers it', (
    tester,
  ) async {
    final phone = PlusPhone()..has(passOf(sam, me: sam));
    await phone.openPass(tester);
    expect(find.byType(TestPassControl), findsNothing);
  });
}
