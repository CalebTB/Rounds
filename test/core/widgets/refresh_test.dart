import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/refresh/refresh_mark.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show strings;
import 'harness.dart';

/// A page with three rows in a refreshing list, inside a toast host.
Widget page(Future<void> Function() onRefresh, {int rows = 3}) => AppRefresh(
  onRefresh: onRefresh,
  child: ListView(
    children: [
      for (var i = 0; i < rows; i++)
        AppListRow(title: 'Row $i', subtitle: 'Birthday Mar 9'),
    ],
  ),
);

Future<void> pumpPage(
  WidgetTester tester,
  Future<void> Function() onRefresh, {
  TargetPlatform platform = TargetPlatform.iOS,
  bool reduceMotion = false,
}) => pumpComponent(
  tester,
  page(onRefresh),
  inList: false,
  platform: platform,
  reduceMotion: reduceMotion,
  around: (child) => ToastHost(child: child),
);

/// How far the list has dropped.
double dropOf(WidgetTester tester) => tester.getTopLeft(find.text('Row 0')).dy;

Future<void> pull(WidgetTester tester) async {
  await tester.fling(find.text('Row 1'), const Offset(0, 500), 1000);
  await tester.pump();
}

void main() {
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    group('on ${platform.name}', () {
      testWidgets('a pull drops the list, the circles gather and breathe, and '
          'it snaps back when the refresh lands', (tester) async {
        final landed = Completer<void>();
        var refreshes = 0;
        await pumpPage(tester, () {
          refreshes++;
          return landed.future;
        }, platform: platform);
        final rest = dropOf(tester);

        await pull(tester);
        // Let the phone's own bounce or stretch finish, and the drop run.
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(refreshes, 1);
        expect(dropOf(tester), closeTo(rest + MotionAmounts.refreshDrop, 0.5));
        expect(find.byType(RefreshMark), findsOneWidget);
        expect(find.byType(CirclesLoader), findsOneWidget);

        landed.complete();
        await tester.pumpAndSettle();
        expect(dropOf(tester), closeTo(rest, 0.5));
        expect(find.byType(RefreshMark), findsNothing);
      });
    });
  }

  testWidgets('the circles come together from apart while the list drops', (
    tester,
  ) async {
    final landed = Completer<void>();
    await pumpPage(tester, () => landed.future);
    await pull(tester);
    // Through the indicator's own snap, to the start of the drop.
    CirclesMark? gathering;
    for (var i = 0; i < 40 && gathering == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final marks = find.byType(CirclesMark).evaluate();
      if (marks.isNotEmpty) {
        final mark = marks.single.widget as CirclesMark;
        if (mark.spread > 0) gathering = mark;
      }
    }
    expect(gathering, isNotNull, reason: 'the circles start apart');
    expect(
      gathering!.spread,
      lessThanOrEqualTo(MotionAmounts.refreshGatherApart),
    );
    expect(gathering.circleScale, lessThan(1));
    landed.complete();
    await tester.pumpAndSettle();
  });

  for (final reduceMotion in [false, true]) {
    final how = reduceMotion ? ', with Reduce Motion on' : '';
    testWidgets('a screen reader hears "Refreshing" once while it runs, as '
        'the board labels it, and never "Loading"$how', (tester) async {
      final semantics = tester.ensureSemantics();
      final landed = Completer<void>();
      await pumpPage(tester, () => landed.future, reduceMotion: reduceMotion);
      expect(find.bySemanticsLabel(strings.refreshingLabel), findsNothing);

      // The first frame the mark shows.
      await pull(tester);
      for (
        var i = 0;
        i < 40 && find.byType(RefreshMark).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byType(RefreshMark), findsOneWidget);
      // Without Reduce Motion the circles are still gathering; with it,
      // the still loader is fading in.
      expect(
        find.byType(CirclesLoader),
        reduceMotion ? findsOneWidget : findsNothing,
      );
      final heard = find.bySemanticsLabel(strings.refreshingLabel);
      expect(heard, findsOneWidget);
      expect(
        tester.getSemantics(heard),
        isSemantics(label: strings.refreshingLabel, isLiveRegion: true),
      );
      expect(find.bySemanticsLabel(strings.loadingLabel), findsNothing);
      final first = tester.getSemantics(heard).id;

      // Breathing: still the one label, on the same node, so it isn't
      // heard again.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(CirclesLoader), findsOneWidget);
      expect(heard, findsOneWidget);
      expect(tester.getSemantics(heard).id, first);
      expect(find.bySemanticsLabel(strings.loadingLabel), findsNothing);

      landed.complete();
      await tester.pumpAndSettle();
      expect(heard, findsNothing);
      semantics.dispose();
    });
  }

  testWidgets('a short list can still be pulled', (tester) async {
    var refreshes = 0;
    await pumpComponent(
      tester,
      page(() async => refreshes++, rows: 1),
      inList: false,
      platform: TargetPlatform.android,
      around: (child) => ToastHost(child: child),
    );
    await tester.fling(find.text('Row 0'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('a failed refresh keeps the list and says so, with Retry', (
    tester,
  ) async {
    var refreshes = 0;
    await pumpPage(tester, () async {
      refreshes++;
      throw Exception('offline');
    });
    final rest = dropOf(tester);

    await pull(tester);
    await tester.pumpAndSettle();
    expect(refreshes, 1);
    expect(find.text('Row 0'), findsOneWidget);
    expect(dropOf(tester), closeTo(rest, 0.5));
    expect(find.text(strings.refreshFailed), findsOneWidget);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(refreshes, 2);
  });

  testWidgets('a refresh that never lands gives up after 10 seconds: the '
      'list snaps back and the toast says so', (tester) async {
    final never = Completer<void>();
    await pumpPage(tester, () => never.future);
    final rest = dropOf(tester);

    await pull(tester);
    await tester.pump(LoadingTiming.giveUpAfter - const Duration(seconds: 1));
    expect(find.text(strings.refreshFailed), findsNothing);
    expect(find.byType(RefreshMark), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(RefreshMark), findsNothing);
    expect(dropOf(tester), closeTo(rest, 0.5));
    expect(find.text(strings.refreshFailed), findsOneWidget);
    expect(find.text('Row 0'), findsOneWidget);
  });

  testWidgets('with Reduce Motion on the list stays put and in view, and '
      'the loader fades in over it, holding still', (tester) async {
    final landed = Completer<void>();
    await pumpPage(tester, () => landed.future, reduceMotion: true);
    final rest = dropOf(tester);

    /// How much of the list shows: every opacity above it, multiplied.
    double listShows() => tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(ListView),
            matching: find.byType(Opacity),
          ),
        )
        .fold(1.0, (all, layer) => all * layer.opacity);

    await pull(tester);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(dropOf(tester), closeTo(rest, 0.5), reason: 'nothing moves');
    expect(listShows(), 1, reason: 'what was on screen stays on screen');
    expect(find.text('Row 0').hitTestable(), findsOneWidget);
    expect(find.byType(CirclesLoader), findsOneWidget);
    final loader = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byType(CirclesLoader),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(loader.opacity.value, 1, reason: 'the loader has faded in');
    expect(
      tester.getTopLeft(find.byType(RefreshMark)).dy,
      lessThan(tester.getBottomLeft(find.text('Row 0')).dy),
      reason: 'the loader sits over the top of the list',
    );
    expect(
      tester.widget<CirclesMark>(find.byType(CirclesMark)).spread,
      0,
      reason: 'the circles never gather from apart',
    );

    landed.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CirclesLoader), findsNothing);
    expect(listShows(), 1);
    expect(dropOf(tester), closeTo(rest, 0.5));
  });
}
