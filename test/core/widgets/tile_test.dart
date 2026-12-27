// Person tiles and Motion 19 · Tile pick in the new sheet look
// (V2LookTransfer, MotionTileLook): surface with the text boxes' 2px fill
// edge at rest, plum, edge and all, with on-plum words and a tick once
// picked; the edge never changes width, so a tile never changes size. The
// fill fades in durationFast, the tick pops in on easePop and goes at once,
// each pick gives a light haptic, and with Reduce Motion on nothing
// scales.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/real_font.dart';
import 'harness.dart';
import 'tile_support.dart';

BoxDecoration groundOf(WidgetTester tester, String name) =>
    tester
            .widget<DecoratedBox>(
              find
                  .descendant(
                    of: tileOf(name),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            )
            .decoration
        as BoxDecoration;

/// The tick's opacity and scale on [name]'s tile.
({double opacity, double scale}) tickOf(WidgetTester tester, String name) {
  final tick = find.descendant(
    of: tileOf(name),
    matching: find.byType(TileTick),
  );
  final opacity = tester
      .widget<Opacity>(
        find.descendant(of: tick, matching: find.byType(Opacity)),
      )
      .opacity;
  final scale = tester
      .widget<Transform>(
        find.descendant(of: tick, matching: find.byType(Transform)),
      )
      .transform
      .getMaxScaleOnAxis();
  return (opacity: opacity, scale: scale);
}

void main() {
  // Real widths, so names fit half the width as they do on a phone.
  setUpAll(loadRoboto);

  testWidgets('at rest a tile is surface with the 2px fill edge and text '
      'words', (tester) async {
    await pumpComponent(tester, const PeopleHost());
    final ground = groundOf(tester, 'Dana');
    expect(ground.color, colors.surface);
    final edge = (ground.border! as Border).top;
    expect(edge.color, colors.fill);
    expect(edge.width, Hairlines.ring);
    expect(ground.borderRadius, BorderRadius.circular(AppRadii.radiusMd));
    expect(inkOf(tester, 'Dana'), colors.text);
    expect(tickOf(tester, 'Dana').opacity, 0);
    expect(
      tester.getSize(tileOf('Dana')).height,
      greaterThanOrEqualTo(AppSizes.rowMin),
    );
  });

  testWidgets('first built picked, a tile is plum with its tick in place', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost(start: {'Jordan'}));
    final ground = groundOf(tester, 'Jordan');
    expect(ground.color, colors.plum);
    final edge = (ground.border! as Border).top;
    expect(edge.color, colors.plum);
    expect(edge.width, Hairlines.ring);
    expect(inkOf(tester, 'Jordan'), colors.onPlum);
    expect(tickOf(tester, 'Jordan'), (opacity: 1.0, scale: 1.0));
    final face = tester.widget<AppAvatar>(
      find.descendant(of: tileOf('Jordan'), matching: find.byType(AppAvatar)),
    );
    expect(face.ring, colors.onPlum);
  });

  testWidgets('a card tile at rest is surface with the outline edge', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost(card: true));
    final ground = groundOf(tester, 'Dana');
    expect(ground.color, colors.surface);
    final edge = (ground.border! as Border).top;
    expect(edge.color, colors.outline);
    expect(edge.width, const BorderSide().width);
    expect(inkOf(tester, 'Dana'), colors.text);
    expect(tickOf(tester, 'Dana').opacity, 0);
  });

  testWidgets('a picked card tile stays surface with a plum ring-wide edge, '
      'text words, the tick and no ring on the face', (tester) async {
    await pumpComponent(
      tester,
      const PeopleHost(card: true, start: {'Jordan'}),
    );
    final ground = groundOf(tester, 'Jordan');
    expect(ground.color, colors.surface);
    final edge = (ground.border! as Border).top;
    expect(edge.color, colors.plum);
    expect(edge.width, Hairlines.ring);
    expect(inkOf(tester, 'Jordan'), colors.text);
    expect(tickOf(tester, 'Jordan'), (opacity: 1.0, scale: 1.0));
    final face = tester.widget<AppAvatar>(
      find.descendant(of: tileOf('Jordan'), matching: find.byType(AppAvatar)),
    );
    expect(face.ring, isNull);
  });

  testWidgets('a plum face on the picked plum tile keeps its on-plum ring, '
      'so it still shows', (tester) async {
    await pumpComponent(tester, const PeopleHost(start: {'You'}));
    expect(groundOf(tester, 'You').color, colors.plum);
    final face = find.descendant(
      of: tileOf('You'),
      matching: find.byType(AppAvatar),
    );
    expect(tester.widget<AppAvatar>(face).color, AvatarColor.plum);
    final circle =
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: face,
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;
    expect(circle.color, colors.plum);
    final ring = (circle.border! as Border).top;
    expect(ring.color, colors.onPlum);
    expect(ring.width, Hairlines.ring);
  });

  testWidgets('a tile that says You has the person\'s own initial in its '
      'face (MvpSantaPair)', (tester) async {
    await pumpComponent(
      tester,
      AppPersonTile(
        name: 'You',
        faceName: 'Caleb',
        color: AvatarColor.plum,
        picked: false,
        onTap: () {},
      ),
    );
    final tile = find.byType(AppPersonTile);
    expect(find.descendant(of: tile, matching: find.text('You')), findsOne);
    expect(find.descendant(of: tile, matching: find.text('C')), findsOne);
    expect(find.descendant(of: tile, matching: find.text('Y')), findsNothing);
  });

  testWidgets('a tap fills it plum in durationFast and pops the tick in', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost());
    await tester.tap(tileOf('Dana'));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(groundOf(tester, 'Dana').color, isNot(colors.surface));
    expect(groundOf(tester, 'Dana').color, isNot(colors.plum));
    expect(tickOf(tester, 'Dana').scale, inExclusiveRange(0, 1.2));
    await tester.pumpAndSettle();
    expect(groundOf(tester, 'Dana').color, colors.plum);
    expect(inkOf(tester, 'Dana'), colors.onPlum);
    expect(tickOf(tester, 'Dana'), (opacity: 1.0, scale: 1.0));
  });

  testWidgets('unpicked, the tick goes at once and the plum empties', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost(start: {'Dana'}));
    await tester.tap(tileOf('Dana'));
    await tester.pump();
    expect(tickOf(tester, 'Dana').opacity, 0);
    await tester.pumpAndSettle();
    expect(groundOf(tester, 'Dana').color, colors.surface);
  });

  testWidgets('picking a tile never moves the words on it, or changes its '
      'size', (tester) async {
    await pumpComponent(tester, const PeopleHost());
    final before = tester.getRect(find.text('Marcus'));
    final tile = tester.getRect(tileOf('Marcus'));
    await tester.tap(tileOf('Marcus'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Marcus')), before);
    expect(tester.getRect(tileOf('Marcus')), tile);
  });

  testWidgets('where many can be picked, each fills on its own', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost());
    await tester.tap(tileOf('Dana'));
    await tester.tap(tileOf('Jordan'));
    await tester.pumpAndSettle();
    expect(groundOf(tester, 'Dana').color, colors.plum);
    expect(groundOf(tester, 'Jordan').color, colors.plum);
  });

  testWidgets('where one can be picked, the old one empties', (tester) async {
    await pumpComponent(
      tester,
      const PeopleHost(start: {'Dana'}, exclusive: true),
    );
    await tester.tap(tileOf('Jordan'));
    await tester.pumpAndSettle();
    expect(groundOf(tester, 'Dana').color, colors.surface);
    expect(groundOf(tester, 'Jordan').color, colors.plum);
  });

  testWidgets('each pick gives a light haptic', (tester) async {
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
    await pumpComponent(tester, const PeopleHost());
    await tester.tap(tileOf('Dana'));
    await tester.tap(tileOf('Dana'));
    expect(haptics, List.filled(2, 'HapticFeedbackType.lightImpact'));
  });

  testWidgets('a screen reader hears a checkbox, ticked once picked', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpComponent(tester, const PeopleHost(start: {'Dana'}));
    expect(
      tester.getSemantics(tileOf('Dana')),
      matchesSemantics(
        label: 'Dana',
        hasCheckedState: true,
        isChecked: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(tileOf('Priya')),
      matchesSemantics(
        label: 'Priya',
        hasCheckedState: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('with Reduce Motion on the tick fades in without scaling', (
    tester,
  ) async {
    await pumpComponent(tester, const PeopleHost(), reduceMotion: true);
    await tester.tap(tileOf('Dana'));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final halfway = tickOf(tester, 'Dana');
    expect(halfway.scale, 1);
    expect(halfway.opacity, inExclusiveRange(0, 1));
    await tester.pump(AppDurations.durationFast);
    expect(tickOf(tester, 'Dana'), (opacity: 1.0, scale: 1.0));
    expect(groundOf(tester, 'Dana').color, colors.plum);
    // Nothing presses smaller either.
    final scales = tester
        .widgetList<Transform>(
          find.descendant(of: tileOf('Dana'), matching: find.byType(Transform)),
        )
        .map((t) => t.transform.getMaxScaleOnAxis());
    expect(scales, everyElement(1));
  });

  testWidgets('the grid lays tiles two per row, an odd one in the first '
      'half', (tester) async {
    await pumpComponent(tester, const PeopleHost());
    final you = tester.getRect(tileOf('You'));
    final dana = tester.getRect(tileOf('Dana'));
    final priya = tester.getRect(tileOf('Priya'));
    expect(dana.top, you.top);
    expect(dana.left - you.right, closeTo(AppSpacing.space2, 0.01));
    expect(dana.width, closeTo(you.width, 0.01));
    expect(priya.left, you.left);
    expect(priya.width, closeTo(you.width, 0.01));
    final jordan = tester.getRect(tileOf('Jordan'));
    expect(jordan.top - you.bottom, closeTo(AppSpacing.space2, 0.01));
  });
}
