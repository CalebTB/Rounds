// The thread builds its rows only as they come into view: these scroll it
// to build a row before a test reads it, and place rows on the thread
// itself, wherever it is scrolled.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'chat_test_kit.dart';

/// The thread's scroll view: the one that scrolls in reverse.
final chatThread = inChat(
  find.byWidgetPredicate(
    (widget) => widget is CustomScrollView && widget.reverse,
  ),
);

/// The thread's scroll position.
ScrollPosition threadPosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: chatThread, matching: find.byType(Scrollable)).first,
    )
    .position;

/// Scrolls the thread up from the newest, half a screen at a time, until
/// [finder] finds its row built, or the top is reached.
Future<void> buildInThread(WidgetTester tester, Finder finder) async {
  if (_built(finder) || chatThread.evaluate().isEmpty) return;
  final position = threadPosition(tester);
  position.jumpTo(position.minScrollExtent);
  await tester.pump();
  while (!_built(finder) && position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      math.min(
        position.pixels + position.viewportDimension / 2,
        position.maxScrollExtent,
      ),
    );
    await tester.pump();
  }
}

/// Where [finder]'s top sits on the thread, however far it is scrolled:
/// larger is further down.
Future<double> threadTopOf(WidgetTester tester, Finder finder) async {
  await buildInThread(tester, finder);
  return tester.getTopLeft(finder).dy - threadPosition(tester).pixels;
}

/// Whether [finder] finds anything now; a `.first` finder throws when it
/// doesn't.
bool _built(Finder finder) {
  try {
    return finder.evaluate().isNotEmpty;
  } on StateError {
    return false;
  }
}
