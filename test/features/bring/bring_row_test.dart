// A thing on the bring list as a row (Caleb, Dec 8: rows in place of the
// boards' tiles, each its own rounded card): its four looks, the × for
// whoever may remove it, what a screen reader hears, the haptics, Motion
// 20 · Claim an item with its fast crossfade, and the largest text on the
// small phone.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/widgets/bring_landing_rows.dart';
import 'package:rounds/features/bring/widgets/bring_row.dart';
import 'package:rounds/features/bring/widgets/bring_tile_look.dart';
import 'package:rounds/features/bring/widgets/bring_tile_motion.dart';

import '../../core/widgets/harness.dart';
import '../../support/app_harness.dart' show strings;
import '../../support/real_font.dart';

const AvatarPerson jordanFace = (
  name: 'Jordan',
  color: AvatarColor.plum,
  photo: null,
  id: 'jordan',
);
const AvatarPerson yourFace = (
  name: 'Casey',
  color: AvatarColor.plum,
  photo: null,
  id: 'casey',
);

/// The row for "Cranberry sauce" as [look], keyed as the screen keys it.
BringRow cranberry(
  BringTileLook look, {
  VoidCallback? onClaim,
  VoidCallback? onUndo,
  VoidCallback? onRemove,
  bool inCard = false,
  String label = 'Cranberry sauce',
}) => BringRow(
  key: const ValueKey('cranberry'),
  label: label,
  look: look,
  face: switch (look) {
    BringTileLook.friends => jordanFace,
    BringTileLook.yours => yourFace,
    _ => null,
  },
  name: switch (look) {
    BringTileLook.friends => 'Jordan',
    BringTileLook.yours => strings.bringYou,
    _ => null,
  },
  onClaim: look == BringTileLook.claimable ? onClaim ?? () {} : null,
  onUndo: look == BringTileLook.yours ? onUndo ?? () {} : null,
  onRemove: onRemove,
  inCard: inCard,
);

/// The grounds painted behind the row.
Iterable<BoxDecoration> groundsOf(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(BringGroundFade),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((box) => box.decoration as BoxDecoration);

/// How far your face has popped in, 1 once it is in.
double faceIn(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.byType(BringFacePop),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

Size rowSize(WidgetTester tester) => tester.getSize(find.byType(BringRow));

List<String?> recordHaptics(WidgetTester tester) {
  final haptics = <String?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        haptics.add(call.arguments as String?);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return haptics;
}

void main() {
  setUpAll(loadRoboto);

  group('the looks', () {
    testWidgets('open and claimable: its own card, Claim at its end on the '
        'same line, row-min tall', (tester) async {
      var claims = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.claimable, onClaim: () => claims++),
      );
      final ground = groundsOf(tester).single;
      expect(ground.color, colors.surface);
      expect(ground.border, Border.all(color: colors.outline));
      expect(ground.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
      final label = tester.getRect(find.text('Cranberry sauce'));
      final claim = tester.getRect(find.byType(AppButton));
      expect(claim.left, greaterThan(label.right));
      expect(claim.center.dy, moreOrLessEquals(label.center.dy, epsilon: 1));
      // The small button: drawn button-sm tall, still a tap-min target.
      expect(
        tester.widget<AppButton>(find.byType(AppButton)).size,
        AppButtonSize.small,
      );
      expect(claim.height, greaterThanOrEqualTo(AppSizes.tapMin));
      expect(rowSize(tester).height, greaterThanOrEqualTo(AppSizes.rowMin));
      await tester.tap(find.text(strings.bringClaim));
      expect(claims, 1);
    });

    testWidgets('open while you claim another: "Still open", no button', (
      tester,
    ) async {
      await pumpComponent(tester, cranberry(BringTileLook.stillOpen));
      expect(find.text(strings.bringStillOpen), findsOneWidget);
      expect(inkOf(tester, strings.bringStillOpen), colors.textMuted);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets("a friend's: their face and name at the end", (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.friends));
      expect(find.byType(AppAvatar), findsOneWidget);
      expect(inkOf(tester, 'Jordan'), colors.textMuted);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets("on the event page's card a row sits on bg, radius-sm", (
      tester,
    ) async {
      await pumpComponent(
        tester,
        cranberry(BringTileLook.friends, inCard: true),
      );
      final ground = groundsOf(tester).single;
      expect(ground.color, colors.bg);
      expect(ground.border, isNull);
      expect(ground.borderRadius, BorderRadius.circular(AppRadii.radiusSm));
    });

    testWidgets('landing, its own ground flashes mint, then settles', (
      tester,
    ) async {
      final flash = ValueNotifier<double>(1);
      addTearDown(flash.dispose);
      await pumpComponent(
        tester,
        BringLanding(
          flash: _Notified(flash),
          child: cranberry(BringTileLook.claimable),
        ),
      );
      expect(groundsOf(tester).single.color, colors.mintTint);
      // The ring stays through the flash; only the fill changes.
      expect(groundsOf(tester).single.border, isNotNull);

      flash.value = 0;
      await tester.pump();
      expect(groundsOf(tester).single.color, colors.surface);
    });

    testWidgets('yours: mint, your face and "You", then Undo', (tester) async {
      var undos = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.yours, onUndo: () => undos++),
      );
      final ground = groundsOf(tester).single;
      expect(ground.color, colors.mintTint);
      expect(ground.border, isNull);
      expect(find.text(strings.bringYou), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppButton)).left,
        greaterThan(tester.getRect(find.text(strings.bringYou)).right),
      );
      expect(faceIn(tester), 1);
      await tester.tap(find.text(strings.bringUndo));
      expect(undos, 1);
    });
  });

  group('the ×', () {
    testWidgets('sits at the very end, named for the thing, a tap-min '
        'target', (tester) async {
      var removes = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.stillOpen, onRemove: () => removes++),
      );
      final badge = find.bySemanticsLabel(
        strings.bringRemove('Cranberry sauce'),
      );
      expect(badge, findsOneWidget);
      final target = tester.getRect(badge);
      expect(target.width, greaterThanOrEqualTo(AppSizes.tapMin));
      expect(target.height, greaterThanOrEqualTo(AppSizes.tapMin));
      expect(
        target.left,
        greaterThanOrEqualTo(
          tester.getRect(find.text(strings.bringStillOpen)).right,
        ),
      );
      await tester.tap(badge);
      expect(removes, 1);
    });

    testWidgets('is not there without a remove', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      expect(find.bySemanticsLabel(RegExp('^Remove')), findsNothing);
    });
  });

  testWidgets('a screen reader hears the thing and who has it, and the '
      'buttons by name', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, cranberry(BringTileLook.friends));
    expect(find.bySemanticsLabel('Cranberry sauce, Jordan'), findsOneWidget);

    await pumpComponent(tester, cranberry(BringTileLook.yours));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Cranberry sauce, ${strings.bringYou}'),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.text(strings.bringUndo)),
      isSemantics(
        label: strings.bringUndo,
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('Claim gives the success haptic, Undo a light one', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await pumpComponent(tester, cranberry(BringTileLook.claimable));
    await tester.tap(find.text(strings.bringClaim));
    await pumpComponent(tester, cranberry(BringTileLook.yours));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.bringUndo));
    expect(haptics, [
      'HapticFeedbackType.successNotification',
      'HapticFeedbackType.lightImpact',
    ]);
  });

  group('Motion 20', () {
    testWidgets('a claim fades the mint in and pops your face, and the row '
        'keeps its size', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      final size = rowSize(tester);
      await pumpComponent(tester, cranberry(BringTileLook.yours));
      await tester.pump(AppDurations.durationFast ~/ 4);
      expect(groundsOf(tester), hasLength(2));
      expect(find.text(strings.bringClaim), findsOneWidget);
      expect(find.text(strings.bringUndo), findsOneWidget);
      expect(faceIn(tester), lessThan(1));
      expect(rowSize(tester), size);

      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(groundsOf(tester), hasLength(1));
      expect(find.text(strings.bringClaim), findsNothing);
      expect(faceIn(tester), 1);
      expect(rowSize(tester), size);
    });

    testWidgets('another claim fades Claim to "Still open" and the row keeps '
        'its height', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      final height = rowSize(tester).height;
      await pumpComponent(tester, cranberry(BringTileLook.stillOpen));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(find.text(strings.bringClaim), findsOneWidget);
      expect(find.text(strings.bringStillOpen), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(strings.bringClaim), findsNothing);
      expect(rowSize(tester).height, height);
    });

    testWidgets('Undo crossfades back: nothing pops', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.yours));
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      await tester.pump(AppDurations.durationFast ~/ 4);
      expect(faceIn(tester), 1);
      expect(find.text(strings.bringClaim), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(strings.bringUndo), findsNothing);
      expect(groundsOf(tester).single.color, colors.surface);
    });

    testWidgets('with Reduce Motion the claim is the fast crossfade alone', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        cranberry(BringTileLook.claimable),
        reduceMotion: true,
      );
      await pumpComponent(
        tester,
        cranberry(BringTileLook.yours),
        reduceMotion: true,
      );
      await tester.pump(AppDurations.durationFast ~/ 4);
      expect(faceIn(tester), 1);
      expect(find.text(strings.bringClaim), findsOneWidget);
      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(find.text(strings.bringClaim), findsNothing);
    });
  });

  testWidgets('every look holds at the largest text on the small phone', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final look in BringTileLook.values)
            BringRow(
              key: ValueKey(look),
              label: 'Sparkling cider and cranberry sauce',
              look: look,
              face: look == BringTileLook.friends ? jordanFace : yourFace,
              name: look == BringTileLook.yours ? strings.bringYou : 'Jordan',
              onClaim: () {},
              onUndo: () {},
              onRemove: () {},
            ),
        ],
      ),
      width: smallPhone,
      textScale: 3.1,
    );
    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(
      find.text('Sparkling cider and cranberry sauce').first,
    );
    expect(label.maxLines, isNull);
    expect(label.style?.fontSize, AppTextStyles.bodyStrong.fontSize);
  });
}

/// A flash the test moves by hand.
class _Notified extends Animation<double>
    with
        AnimationLazyListenerMixin,
        AnimationLocalListenersMixin,
        AnimationLocalStatusListenersMixin {
  _Notified(this._at);

  final ValueNotifier<double> _at;

  @override
  double get value => _at.value;

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void didStartListening() => _at.addListener(notifyListeners);

  @override
  void didStopListening() => _at.removeListener(notifyListeners);
}
