// What the app icon tests share: a phone whose icon can be swapped, a
// server that says which groups have Rounds+, and the way into the picker.
import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/app_icon/phone_app_icon.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/app_icon/app_icon_mark.dart';
import 'package:rounds/features/app_icon/app_icon_providers.dart';
import 'package:rounds/features/app_icon/app_icon_repository.dart';
import 'package:rounds/features/app_icon/app_icon_row.dart';
import 'package:rounds/features/app_icon/app_icon_screen.dart';

import '../../support/fake_group_limits_repository.dart';

/// A phone's Home Screen icon. An iPhone unless [can] is false; wearing
/// [name], the first icon when null. Each swap is kept in [changes].
class FakePhoneAppIcon implements PhoneAppIcon {
  FakePhoneAppIcon({this.can = true, this.name});

  bool can;
  String? name;

  /// While true, the phone won't swap.
  bool refuses = false;

  /// While true, the phone swaps and then answers with an error, as the
  /// iOS 26.3 simulator does when its own message fails to show.
  bool swapsThenErrors = false;

  /// While set, a swap waits on it.
  Completer<void>? hold;
  final List<String?> changes = [];

  @override
  Future<bool> canChange() async => can;

  @override
  Future<String?> current() async => name;

  @override
  Future<void> change(String? name) async {
    await hold?.future;
    if (refuses) throw const PhoneAppIconRefused();
    changes.add(name);
    this.name = name;
    if (swapsThenErrors) throw const PhoneAppIconRefused();
  }
}

/// The server's answer to "which of these groups have Rounds+": [every]
/// one, or those in [groups]. It throws [failure] while one is set, and
/// counts each time it is [asked]. [limits] is the same server's answer to
/// `group_limits`, which Settings' row reads.
class FakeAppIconRepository implements AppIconRepository {
  FakeAppIconRepository({this.every = false, Set<String>? groups})
    : groups = groups ?? {};

  bool every;
  final Set<String> groups;
  Object? failure;
  int asked = 0;

  /// What a test passes as `pumpApp`'s `groupLimits`.
  late final limits = _LimitsOf(this);

  bool has(String groupId) => every || groups.contains(groupId);

  /// Rounds+ starts in every group, or ends in all, and the phone hears a
  /// pass change.
  void nowEvery(bool plus) {
    every = plus;
    limits.passChanged();
  }

  @override
  Future<Set<String>> groupsWithPlus(List<String> groupIds) async {
    asked++;
    final failed = failure;
    if (failed != null) throw failed;
    return {
      for (final id in groupIds)
        if (has(id)) id,
    };
  }
}

class _LimitsOf extends FakeGroupLimitsRepository {
  _LimitsOf(this._server);

  final FakeAppIconRepository _server;

  @override
  Future<GroupLimits> read(String groupId) async {
    // For its record of reads, its hold and its error.
    await super.read(groupId);
    return _server.has(groupId) ? fakePlusGroupLimits : fakeFreeGroupLimits;
  }
}

/// What a test passes as `pumpApp`'s overrides to put the app on [phone]
/// and [server].
List<Override> appIconOn(
  FakePhoneAppIcon phone,
  FakeAppIconRepository server,
) => [
  phoneAppIconProvider.overrideWithValue(phone),
  appIconRepositoryProvider.overrideWithValue(server),
];

/// Opens the app icon picker over Settings on the Home tab.
Future<void> openAppIcon(WidgetTester tester, {bool settle = true}) async {
  GoRouter.of(
    tester.element(find.byType(AppTabBar)),
  ).go(AppRoutes.appIconOn(AppRoutes.home));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// [finder] on the picker only.
Finder onAppIcon(Finder finder) =>
    find.descendant(of: find.byType(AppIconScreen), matching: finder);

/// [choice]'s row in the picker.
Finder iconRow(AppIconChoice choice) => onAppIcon(
  find.byWidgetPredicate(
    (widget) => widget is AppIconRow && widget.choice == choice,
  ),
);

/// The mark at the end of [choice]'s row.
AppIconMarkKind markOf(WidgetTester tester, AppIconChoice choice) =>
    tester.widget<AppIconRow>(iconRow(choice)).mark;

/// Scrolls [choice]'s row into view and taps it, then lets Motion 63's
/// check finish.
Future<void> tapIcon(WidgetTester tester, AppIconChoice choice) async {
  await tester.ensureVisible(iconRow(choice));
  await tester.pumpAndSettle();
  await tester.tap(iconRow(choice));
  await tester.pump();
  await tester.pump(AppDurations.durationFast);
}
