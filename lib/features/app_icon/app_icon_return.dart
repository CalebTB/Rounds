import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_icon/phone_app_icon.dart';
import '../../core/auth/auth_providers.dart';
import 'app_icon_choice.dart';
import 'app_icon_providers.dart';

/// Puts the phone's icon back to Standard once none of the person's
/// groups has Rounds+ any more (plus-2, Done when: "a lapse returns … the
/// icon to the standard one").
///
/// It asks only when the phone wears another icon, and changes nothing
/// unless the server has answered that no group of theirs has Rounds+: a
/// phone that is offline, or a server that can't be reached, leaves the
/// icon alone. The iPhone shows its own message when the icon changes.
class AppIconReturnCheck {
  AppIconReturnCheck(this._ref);

  final Ref _ref;
  bool _running = false;

  Future<void> run() async {
    if (_running || _ref.read(currentPersonProvider) == null) return;
    _running = true;
    try {
      final phone = _ref.read(phoneAppIconProvider);
      if (!await phone.canChange()) return;
      if (await phone.current() == null) return;
      // Asked now: a picker left open, here or behind another tab, keeps
      // the answer it had. Held while it is read: nothing else may be
      // watching it.
      _ref.invalidate(appIconPassProvider);
      final pass = _ref.listen(appIconPassProvider.future, (_, _) {});
      try {
        if ((await pass.read()).on) return;
      } finally {
        pass.close();
      }
      await _ref
          .read(appIconPickedProvider.notifier)
          .pick(AppIconChoice.standard);
    } catch (_) {
      // Not known, or the phone refused: the next open asks again.
    } finally {
      _running = false;
    }
  }
}

/// The app's one [AppIconReturnCheck].
final appIconReturnCheckProvider = Provider<AppIconReturnCheck>(
  AppIconReturnCheck.new,
);

/// Runs the [AppIconReturnCheck] each time the app is opened while this
/// shows: when it is first built, and each time the app comes back to the
/// front. The app shell puts it around the tabs.
class AppIconReturn extends ConsumerStatefulWidget {
  const AppIconReturn({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppIconReturn> createState() => _AppIconReturnState();
}

class _AppIconReturnState extends ConsumerState<AppIconReturn> {
  late final AppLifecycleListener _opens = AppLifecycleListener(
    onResume: _check,
  );

  @override
  void initState() {
    super.initState();
    _opens;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _opens.dispose();
    super.dispose();
  }

  void _check() {
    if (mounted) unawaited(ref.read(appIconReturnCheckProvider).run());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
