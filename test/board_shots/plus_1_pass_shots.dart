// Rounds+ piece 1 (the join) · The pass: the Buy screen in every state and
// the thank-you it turns into, Rounds+ on top of Group settings, and the
// pass page. Sam's The Usuals unless a board says otherwise.
//
// `V2PlusBuyApple` is Apple's own sheet, so it has no shot. The Android
// boards are an iPhone's app here, as every shot is, on a phone that can't
// buy.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/plus/buy/buy_offer_view.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/plus/pass/pass_failure.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';

import '../features/app_icon/app_icon_kit.dart';
import '../features/events/events_support.dart' show central;
import '../features/manage/manage_test_kit.dart' show openManage;
import '../features/photos/album/album_test_kit.dart' show boardAlbum;
import '../features/plus/buy/buy_test_kit.dart';
import '../features/plus/manage/plus_row_kit.dart'
    hide manageOf, sam, jordan, alex;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'photo_shot_kit.dart' show readShotPicture;

// --- The Buy screen ---

/// The small phone of the "Large" boards: 375x667, a 20 pt status bar and
/// no home indicator.
const _smallPhone = Phone(
  'phone 375x667',
  Size(375, 667),
  FakeViewPadding(top: 20),
);

/// Their text size: `body` at 23, as they draw it.
const double _largeText = 23 / 17;

/// The three photos under the title, read before the app is pumped so the
/// first shot has them too.
const _fanPhotos = [
  'assets/photos/plus_cabin.jpg',
  'assets/photos/plus_lake.jpg',
  'assets/photos/plus_friends.jpg',
];

/// Opens Sam's Buy screen for The Usuals, once [before] has set it up, and
/// gets it to its state with [then].
Future<void> Function(WidgetTester tester) _buy({
  void Function(BuyWorld world)? before,
  Future<void> Function(WidgetTester tester, BuyWorld world)? then,
  Phone phone = everydayPhone,
  double textScale = 1,
}) => (tester) async {
  await tester.runAsync(() async {
    for (final photo in _fanPhotos) {
      await readShotPicture(AssetImage(photo));
    }
  });
  final world = BuyWorld();
  before?.call(world);
  await world.open(tester, phone: phone, textScale: textScale);
  await then?.call(tester, world);
};

/// Pays for the yearly plan, and the store says [event].
Future<void> _paid(
  WidgetTester tester,
  BuyWorld world,
  PlusStoreEvent event,
) async {
  await pay(tester);
  world.store.say(event);
  await tester.pumpAndSettle();
}

final List<BoardShot> _buyShots = [
  BoardShot(
    board: 'V2PlusBuy',
    dark: 'DarkV2PlusBuy',
    displayFont: true,
    open: _buy(),
  ),
  BoardShot(
    board: 'V2PlusBuyMonthly',
    dark: 'DarkV2PlusBuyMonthly',
    displayFont: true,
    open: _buy(
      then: (tester, world) async {
        await tester.tap(find.text(strings.plusBuyMonthly));
        await tester.pumpAndSettle();
      },
    ),
  ),
  BoardShot(
    board: 'V2PlusBuying',
    dark: 'DarkV2PlusBuying',
    displayFont: true,
    open: _buy(then: (tester, world) => pay(tester)),
  ),
  BoardShot(
    board: 'V2PlusThanks',
    dark: 'DarkV2PlusThanks',
    displayFont: true,
    open: _buy(
      before: (world) => world.world.add(
        'Bonfire night',
        central(const CalendarDay(2026, 11, 14), 19),
      ),
      then: (tester, world) async {
        await pay(tester);
        world.turnOn();
        await tester.pumpAndSettle();
      },
    ),
  ),
  BoardShot(
    board: 'V2PlusBuyFailed',
    dark: 'DarkV2PlusBuyFailed',
    displayFont: true,
    open: _buy(
      then: (tester, world) => _paid(tester, world, PlusStoreEvent.failed),
    ),
  ),
  BoardShot(
    board: 'V2PlusBuySlow',
    dark: 'DarkV2PlusBuySlow',
    displayFont: true,
    open: _buy(
      then: (tester, world) async {
        await pay(tester);
        await tenSeconds(tester);
      },
    ),
  ),
  BoardShot(
    board: 'V2PlusBuyPending',
    dark: 'DarkV2PlusBuyPending',
    displayFont: true,
    open: _buy(
      then: (tester, world) => _paid(tester, world, PlusStoreEvent.waiting),
    ),
  ),
  BoardShot(
    board: 'V2PlusTaken',
    dark: 'DarkV2PlusTaken',
    displayFont: true,
    open: _buy(
      before: (world) => world
        ..turnOn(buyer: testPeople[1])
        ..passes.purchaseFailure = const PassFailure(PassFailureKind.alreadyOn),
    ),
  ),
  BoardShot(
    board: 'V2PlusRestoreNone',
    dark: 'DarkV2PlusRestoreNone',
    displayFont: true,
    open: _buy(
      then: (tester, world) async {
        await tester.tap(find.text(strings.plusBuyRestore));
        await tester.pump();
        world.store.say(PlusStoreEvent.nothingToRestore);
        await tester.pumpAndSettle();
      },
    ),
  ),
  BoardShot(
    board: 'V2PlusBuyAgain',
    dark: 'DarkV2PlusBuyAgain',
    displayFont: true,
    open: _buy(before: (world) => world.ended()),
  ),
  BoardShot(
    board: 'V2PlusDroidBuy',
    dark: 'DarkV2PlusDroidBuy',
    displayFont: true,
    open: _buy(before: (world) => world.store.canBuy = false),
  ),
  BoardShot(
    board: 'V2PlusBuyLarge',
    dark: 'DarkV2PlusBuyLarge',
    displayFont: true,
    open: _buy(phone: _smallPhone, textScale: _largeText),
  ),
  BoardShot(
    board: 'V2PlusBuyLargeEnd',
    dark: 'DarkV2PlusBuyLargeEnd',
    displayFont: true,
    open: _buy(
      phone: _smallPhone,
      textScale: _largeText,
      then: (tester, world) async {
        final scroll = tester
            .state<ScrollableState>(
              find
                  .descendant(
                    of: find.byType(BuyOfferView),
                    matching: find.byType(Scrollable),
                  )
                  .first,
            )
            .position;
        scroll.jumpTo(scroll.maxScrollExtent);
        await tester.pumpAndSettle();
      },
    ),
  ),
];

// --- Group settings and the pass page ---

/// [me]'s app, the boards' album in it, The Usuals with [pass] as [me]
/// sees it, on a phone that can swap its icon.
Future<PlusPhone> _app(
  WidgetTester tester, {
  TestPerson? me,
  GroupPass Function(TestPerson me)? pass,
  bool album = true,
  bool canBuy = true,
}) async {
  final phone = PlusPhone(me: me, canBuy: canBuy);
  if (album) phone.photos.albums = {phone.group: boardAlbum};
  if (pass != null) phone.has(pass(phone.me));
  await phone.open(
    tester,
    overrides: canBuy
        ? appIconOn(FakePhoneAppIcon(), FakeAppIconRepository(every: true))
        : const [],
  );
  await openManage(tester);
  return phone;
}

/// The pass page over Group settings, for [me].
Future<void> _pass(
  WidgetTester tester, {
  TestPerson? me,
  required GroupPass Function(TestPerson me) pass,
  bool canBuy = true,
}) async {
  await _app(tester, me: me, pass: pass, canBuy: canBuy);
  await tapAndSettle(tester, plusRow());
}

final _sam = testPeople[0];
final _alex = testPeople[2];

/// The boards' pass: Sam's, yearly, renewing on Jan 9, 2028.
GroupPass _sams(TestPerson me) => passOf(_sam, me: me);

/// It ended on Nov 15.
GroupPass _ended(TestPerson me) => passOf(
  _sam,
  me: me,
  state: PassState.lapsed,
  until: DateTime.utc(2026, 11, 15, 18),
);

final List<BoardShot> _groupShots = [
  BoardShot(
    board: 'V2PlusManageFree',
    dark: 'DarkV2PlusManageFree',
    open: (tester) => _app(tester, album: false),
  ),
  BoardShot(
    board: 'V2PlusManageOn',
    dark: 'DarkV2PlusManageOn',
    open: (tester) => _app(tester, pass: _sams),
  ),
  BoardShot(
    board: 'V2PlusManageMember',
    dark: 'DarkV2PlusManageMember',
    open: (tester) => _app(tester, me: _alex, pass: _sams),
  ),
  BoardShot(
    board: 'V2PlusManageLapsed',
    dark: 'DarkV2PlusManageLapsed',
    open: (tester) => _app(tester, pass: _ended),
  ),
  BoardShot(
    board: 'V2PlusRestored',
    dark: 'DarkV2PlusRestored',
    open: (tester) async {
      final phone = await _app(tester, pass: _ended);
      await tester.tap(find.text(strings.plusPassRenew));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.plusBuyRestore));
      await tester.pump();
      phone.has(_sams(phone.me));
      phone.store.say(PlusStoreEvent.turnedOn);
      // Until the screen is down, the toast up and Rounds+ on, and not
      // until the toast has gone again.
      for (var i = 0; i < 4; i++) {
        await tester.pump(AppDurations.durationSlow);
      }
    },
  ),
  BoardShot(
    board: 'V2PlusPass',
    dark: 'DarkV2PlusPass',
    open: (tester) => _pass(tester, pass: _sams),
  ),
  BoardShot(
    board: 'V2PlusPassMember',
    dark: 'DarkV2PlusPassMember',
    open: (tester) => _pass(tester, me: _alex, pass: _sams),
  ),
  BoardShot(
    board: 'V2PlusPassGrace',
    dark: 'DarkV2PlusPassGrace',
    open: (tester) => _pass(
      tester,
      pass: (me) => passOf(
        _sam,
        me: me,
        state: PassState.grace,
        until: DateTime.utc(2028, 1, 25, 18),
      ),
    ),
  ),
  BoardShot(
    board: 'V2PlusPassEnding',
    dark: 'DarkV2PlusPassEnding',
    open: (tester) =>
        _pass(tester, pass: (me) => passOf(_sam, me: me, renews: false)),
  ),
  BoardShot(
    board: 'V2PlusPassLeft',
    dark: 'DarkV2PlusPassLeft',
    open: (tester) => _pass(
      tester,
      me: _alex,
      pass: (me) => passOf(_sam, me: me, renews: false, inGroup: false),
    ),
  ),
  BoardShot(
    board: 'V2PlusDroidManageFree',
    dark: 'DarkV2PlusDroidManageFree',
    open: (tester) => _app(tester, me: _alex, album: false, canBuy: false),
  ),
  BoardShot(
    board: 'V2PlusDroidPass',
    dark: 'DarkV2PlusDroidPass',
    open: (tester) => _pass(tester, me: _alex, pass: _sams, canBuy: false),
  ),
];

final List<BoardShot> plus1PassShots = [..._buyShots, ..._groupShots];
