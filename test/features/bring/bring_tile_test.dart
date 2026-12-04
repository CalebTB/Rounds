// A thing on the bring list as a tile (MvpBring, MvpBringMine,
// MvpBringHost; Motion 20 · Claim an item): its four looks, the × for
// whoever may remove it, what a screen reader hears, the haptics, the
// claim's motion and its fast crossfade, and the largest text on the
// small phone.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/bring/widgets/bring_tile.dart';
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

/// The tile for "Cranberry sauce" as [look], keyed as the screen keys it.
BringTile cranberry(
  BringTileLook look, {
  VoidCallback? onClaim,
  VoidCallback? onUndo,
  VoidCallback? onRemove,
  bool onCard = false,
}) => BringTile(
  key: const ValueKey('cranberry'),
  label: 'Cranberry sauce',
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
  onCard: onCard,
);

/// The boxes painted on the tile, ground and outline.
Iterable<BoxDecoration> groundsOf(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(BringGroundFade),
        matching: find.byType(DecoratedBox),
      ),
    )
    .map((box) => box.decoration as BoxDecoration);

/// How far your face has popped in, 1 once it is in: the circle opens
/// around it and it fades in on the same curve. Nothing under it scales,
/// so an initial never changes size (build rule 6).
double faceScale(WidgetTester tester) {
  final face = find.byType(BringFacePop);
  expect(
    find.descendant(of: face, matching: find.byType(Transform)),
    findsNothing,
  );
  return tester
      .widget<Opacity>(
        find.descendant(of: face, matching: find.byType(Opacity)).first,
      )
      .opacity;
}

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
    testWidgets('open and claimable: the lavender outline and Claim', (
      tester,
    ) async {
      var claims = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.claimable, onClaim: () => claims++),
      );
      final ground = groundsOf(tester).single;
      expect(ground.color, isNull);
      expect(
        ground.border,
        Border.all(color: colors.lavender, width: Hairlines.ring),
      );
      expect(find.text('Cranberry sauce'), findsOneWidget);
      expect(
        tester.getRect(find.text(strings.bringClaim)).top,
        greaterThan(tester.getRect(find.text('Cranberry sauce')).bottom),
      );
      expect(
        tester.getSize(find.byType(BringTile)).height,
        greaterThanOrEqualTo(AppSizes.dateTileLg),
      );
      await tester.tap(find.text(strings.bringClaim));
      expect(claims, 1);
    });

    testWidgets('open while you claim another: the outline and "Still '
        'open"', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.stillOpen));
      expect(groundsOf(tester).single.border?.top.color, colors.lavender);
      expect(find.text(strings.bringStillOpen), findsOneWidget);
      expect(inkOf(tester, strings.bringStillOpen), colors.textMuted);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets("a friend's: surface with the edge, their face and name", (
      tester,
    ) async {
      await pumpComponent(tester, cranberry(BringTileLook.friends));
      final ground = groundsOf(tester).single;
      expect(ground.color, colors.surface);
      expect(ground.border, Border.all(color: colors.outline));
      expect(find.byType(AppAvatar), findsOneWidget);
      expect(inkOf(tester, 'Jordan'), colors.textMuted);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets("a friend's on the event page's card sits on bg", (
      tester,
    ) async {
      await pumpComponent(
        tester,
        cranberry(BringTileLook.friends, onCard: true),
      );
      expect(groundsOf(tester).single.color, colors.bg);
    });

    testWidgets('yours: mint, your face and "You", Undo at the end', (
      tester,
    ) async {
      var undos = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.yours, onUndo: () => undos++),
      );
      final ground = groundsOf(tester).single;
      expect(ground.color, colors.mintTint);
      expect(ground.border, isNull);
      expect(find.text(strings.bringYou), findsOneWidget);
      final tile = tester.getRect(find.byType(BringTile));
      final undo = tester.getRect(find.byType(AppButton));
      expect(tile.right - undo.right, moreOrLessEquals(AppSpacing.space3));
      expect(faceScale(tester), 1);
      await tester.tap(find.text(strings.bringUndo));
      expect(undos, 1);
    });
  });

  group('the ×', () {
    testWidgets('is named for the thing, a tap-min target, and the label '
        'keeps clear of it', (tester) async {
      var removes = 0;
      await pumpComponent(
        tester,
        cranberry(BringTileLook.friends, onRemove: () => removes++),
      );
      final badge = find.bySemanticsLabel(
        strings.bringRemove('Cranberry sauce'),
      );
      expect(badge, findsOneWidget);
      final target = tester.getSize(badge);
      expect(target.width, greaterThanOrEqualTo(AppSizes.tapMin));
      expect(target.height, greaterThanOrEqualTo(AppSizes.tapMin));
      final tile = tester.getRect(find.byType(BringTile));
      final label = tester.getRect(find.text('Cranberry sauce'));
      expect(
        tile.right - label.right,
        greaterThanOrEqualTo(AppSpacing.space3 + AppSpacing.space6),
      );
      await tester.tap(badge);
      expect(removes, 1);
    });

    testWidgets('is not there without a remove', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      expect(find.byType(AppIcon), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Remove')), findsNothing);
    });
  });

  testWidgets('a screen reader hears the thing and who has it, and the '
      'buttons by name', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, cranberry(BringTileLook.friends));
    expect(find.bySemanticsLabel('Cranberry sauce, Jordan'), findsOneWidget);

    await pumpComponent(tester, cranberry(BringTileLook.yours));
    // Undo is heard once it has faded in.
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
    testWidgets('a claim fades the mint in, pops your face and fades Undo in '
        'where Claim was', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      final size = tester.getSize(find.byType(BringTile));
      await pumpComponent(tester, cranberry(BringTileLook.yours));
      await tester.pump(AppDurations.durationFast ~/ 4);
      // Both grounds while the mint fades in over the outline.
      expect(groundsOf(tester).map((g) => g.color), contains(colors.mintTint));
      expect(groundsOf(tester), hasLength(2));
      expect(find.text(strings.bringClaim), findsOneWidget);
      expect(find.text(strings.bringUndo), findsOneWidget);
      expect(faceScale(tester), lessThan(1));
      expect(tester.getSize(find.byType(BringTile)), size);

      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(groundsOf(tester), hasLength(1));
      expect(find.text(strings.bringClaim), findsNothing);
      expect(faceScale(tester), 1);
      expect(tester.getSize(find.byType(BringTile)), size);
    });

    testWidgets('another claim fades Claim to "Still open"', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      await pumpComponent(tester, cranberry(BringTileLook.stillOpen));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(find.text(strings.bringClaim), findsOneWidget);
      expect(find.text(strings.bringStillOpen), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(strings.bringClaim), findsNothing);
      expect(
        tester.getSize(find.byType(BringTile)).height,
        greaterThanOrEqualTo(AppSizes.dateTileLg),
      );
    });

    testWidgets('Undo is a plain crossfade back: nothing pops', (tester) async {
      await pumpComponent(tester, cranberry(BringTileLook.yours));
      await pumpComponent(tester, cranberry(BringTileLook.claimable));
      await tester.pump(AppDurations.durationFast ~/ 4);
      expect(faceScale(tester), 1);
      expect(find.text(strings.bringClaim), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text(strings.bringUndo), findsNothing);
      expect(groundsOf(tester).single.color, isNull);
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
      expect(faceScale(tester), 1);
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
      AppTileGrid(
        tiles: [
          for (final look in BringTileLook.values)
            BringTile(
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
