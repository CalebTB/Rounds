import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../pushes/chat_on_screen.dart';
import '../pushes/device_registration.dart';
import '../pushes/push_messages.dart';
import '../pushes/push_providers.dart';
import '../widgets/widgets.dart';
import 'push_taps.dart';

/// Pushes, app-wide, around the router's screens: keeps this phone
/// registered (`DeviceRegistration`), registering again each time the app
/// comes back to the front; opens what a tapped push is about
/// (`PushTapOpener`); and drops in the in-app banner for each push that
/// arrives while the app is open (Motion 9), but not for a chat message
/// about the chat on screen, which just arrives in its thread
/// (`ChatOnScreen`).
///
/// It listens to the push service's arrivals itself, so the same push
/// twice still shows twice.
class AppPushes extends ConsumerStatefulWidget {
  const AppPushes({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppPushes> createState() => _AppPushesState();
}

class _AppPushesState extends ConsumerState<AppPushes> {
  late final AppLifecycleListener _lifecycle;
  PushMessages? _from;
  Stream<AppBannerMessage> _banners = const Stream.empty();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(ref.read(deviceRegistrationProvider).resumed()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// The banners for [messages]' arrivals, made once per push service so
  /// the host keeps one subscription.
  Stream<AppBannerMessage> _bannersFrom(PushMessages messages) {
    if (!identical(messages, _from)) {
      _from = messages;
      _banners = messages.arrivals
          .where(
            (arrival) => !ref.read(chatOnScreenProvider).shown(arrival.target),
          )
          .map(
            (arrival) => AppBannerMessage(
              title: arrival.title,
              body: arrival.body,
              onOpen: () => ref.read(pushTapsProvider).open(arrival.target),
            ),
          );
    }
    return _banners;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(deviceRegistrationProvider);
    ref.watch(pushTapsProvider);
    return PushBannerHost(
      messages: _bannersFrom(ref.watch(pushMessagesProvider)),
      child: widget.child,
    );
  }
}
