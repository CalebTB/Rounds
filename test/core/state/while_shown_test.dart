// WhileShown keeps a screen's live updates open only while it is on
// screen: not while its tickers are off, and not while the app has left
// the front, coming back to listen again when it returns (Sprint 5,
// "Counts on Who's coming update live").
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/state/while_shown.dart';

/// Counts how often a live feed is opened and closed.
class Feed {
  int opened = 0;
  int closed = 0;

  bool get open => opened > closed;
}

void main() {
  late Feed feed;
  late Provider<int> live;

  setUp(() {
    feed = Feed();
    live = Provider.autoDispose<int>((ref) {
      feed.opened++;
      ref.onDispose(() => feed.closed++);
      return 0;
    });
  });

  Future<void> pump(WidgetTester tester, {bool ticking = true}) =>
      tester.pumpWidget(
        ProviderScope(
          child: TickerMode(
            enabled: ticking,
            child: WhileShown(listen: live, child: const SizedBox.shrink()),
          ),
        ),
      );

  Future<void> goTo(WidgetTester tester, List<AppLifecycleState> states) async {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
  }

  tearDown(() {
    // Leave the binding in front for the next test.
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('listens while shown, and stops while its tickers are off', (
    tester,
  ) async {
    await pump(tester);
    expect(feed.open, isTrue);
    await pump(tester, ticking: false);
    await tester.pump();
    expect(feed.open, isFalse);
    await pump(tester);
    expect((feed.open, feed.opened), (true, 2));
  });

  testWidgets('stops once the app leaves the front, and listens again when '
      'it comes back', (tester) async {
    await pump(tester);
    expect((feed.open, feed.opened), (true, 1));

    // To the background, through the states a phone passes.
    await goTo(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    expect(feed.open, isFalse, reason: 'nothing listens in the background');

    await goTo(tester, [AppLifecycleState.hidden, AppLifecycleState.inactive]);
    expect(feed.open, isFalse, reason: 'not yet in front');

    await goTo(tester, [AppLifecycleState.resumed]);
    expect((feed.open, feed.opened), (true, 2));
  });

  testWidgets('a moment out of the front, such as the app switcher, stops '
      'it too', (tester) async {
    await pump(tester);
    await goTo(tester, [AppLifecycleState.inactive]);
    expect(feed.open, isFalse);
    await goTo(tester, [AppLifecycleState.resumed]);
    expect((feed.open, feed.opened), (true, 2));
  });

  testWidgets('built while the app is away, it waits for the front', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await pump(tester);
    expect(feed.opened, 0);
    await goTo(tester, [AppLifecycleState.resumed]);
    expect((feed.open, feed.opened), (true, 1));
  });
}
