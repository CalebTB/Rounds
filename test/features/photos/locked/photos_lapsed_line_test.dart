// The line over photos after Rounds+ ends (photos-1 Part E; hidden-1 took
// its Renew away; V2PhotosLapsed, V2AlbumLapsed).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/photos/locked/photos_lapsed_line.dart';

import '../../../support/app_harness.dart';
import '../../../support/real_font.dart';
import '../../event/event_test_kit.dart';

/// Pushes [child] over Home, inside the Home tab as an event's page is, in
/// the whole app, inside a page's margins and scroll view, as the event's
/// Photos page and the album place it.
Future<void> _open(
  WidgetTester tester,
  Widget page, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final world = EventWorld(taylor);
  await pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    clock: world.clock,
    timeZone: zone,
    phone: phone,
    textScale: textScale,
  );
  unawaited(
    Navigator.of(tester.element(find.byType(HomeScreen))).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.space4),
              child: page,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRoboto);

  group('the line after Rounds+ ends', () {
    // 3 AM on Mar 4 in UTC is still the evening of Mar 3 in Central. The
    // tests' today is Nov 28, 2026.
    final ended = DateTime.utc(2026, 3, 4, 3);

    testWidgets('says the day it ended as the phone’s calendar read it, '
        'and that the photos stay, with no button (hidden-1; Caleb, Dec 27, '
        '2026)', (tester) async {
      await _open(tester, PhotosLapsedLine(endedAt: ended));
      final line = tester.getRect(find.byType(PhotosLapsedLine));
      expect(line.left, AppSpacing.space4);
      expect(line.right, everydayPhone.size.width - AppSpacing.space4);

      final title = find.text('Rounds+ ended on Mar 3');
      final kept = find.text('You can still see and save every photo.');
      expect(tester.getRect(title).left, line.left + AppSpacing.space3);
      expect(tester.getRect(kept).top, tester.getRect(title).bottom);

      // Nothing to tap: only Group settings leads to Rounds+.
      expect(
        find.descendant(
          of: find.byType(PhotosLapsedLine),
          matching: find.byType(Pressable),
        ),
        findsNothing,
      );
      expect(find.text('Renew'), findsNothing);

      // On `sunny-tint`, in `sunny-ink`.
      final colors = tester.element(title).colors;
      final ground = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PhotosLapsedLine),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final box = ground.decoration as BoxDecoration;
      expect(box.color, colors.sunnyTint);
      expect(box.borderRadius, BorderRadius.circular(AppRadii.radiusSm));
      expect(
        tester.widget<Text>(title).style,
        AppTextStyles.calloutStrong.copyWith(color: colors.sunnyInk),
      );
      expect(
        tester.widget<Text>(kept).style,
        AppTextStyles.footnote.copyWith(color: colors.sunnyInk),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('adds the year once it ended in another year', (tester) async {
      await _open(
        tester,
        PhotosLapsedLine(endedAt: DateTime.utc(2025, 3, 4, 3)),
      );
      expect(find.text('Rounds+ ended on Mar 3, 2025'), findsOneWidget);
    });

    testWidgets('a screen reader hears both lines', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, PhotosLapsedLine(endedAt: ended));
      expect(find.bySemanticsLabel('Rounds+ ended on Mar 3'), findsOneWidget);
      expect(
        find.bySemanticsLabel('You can still see and save every photo.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('reads “Rounds+ ended” when the day isn’t known', (
      tester,
    ) async {
      await _open(tester, const PhotosLapsedLine(endedAt: null));
      expect(find.text('Rounds+ ended'), findsOneWidget);
      expect(
        find.text('You can still see and save every photo.'),
        findsOneWidget,
      );
    });

    for (final phone in [smallestPhone, largestPhone]) {
      for (final textScale in phoneTextScales) {
        testWidgets('holds on the ${phone.name} at $textScale times the text '
            'size', (tester) async {
          await _open(
            tester,
            PhotosLapsedLine(endedAt: ended),
            phone: phone,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          final line = tester.getRect(find.byType(PhotosLapsedLine));
          for (final words in [
            'Rounds+ ended on Mar 3',
            'You can still see and save every photo.',
          ]) {
            final at = tester.getRect(find.text(words));
            expect(at.left, greaterThanOrEqualTo(line.left), reason: words);
            expect(at.right, lessThanOrEqualTo(line.right), reason: words);
          }
        });
      }
    }

    testWidgets('takes the dark theme’s colours in dark', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await _open(tester, const PhotosLapsedLine(endedAt: null));
      expect(
        tester.widget<Text>(find.text('Rounds+ ended')).style!.color,
        AppColors.dark.sunnyInk,
      );
    });
  });
}
