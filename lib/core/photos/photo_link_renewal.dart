import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../clock/clock_provider.dart';

/// How long a photo's link works, for profile and group photos alike
/// (review S-04, Sprint 16.7): hours, not a week, so someone taken out of a
/// group soon can't load its photos from a link they kept.
const photoLinkLife = Duration(hours: 6);

/// How old the links may be when the app comes back before they are made
/// again: half their life, so a link made before the phone was put away
/// never runs out on screen after it is picked up.
const photoLinkRenewAfter = Duration(hours: 3);

/// Which round of photo links is current. The link providers watch it, so
/// when it moves on every face and group mark asks for a fresh link.
///
/// It moves on when the app comes back to the front and the links are
/// [photoLinkRenewAfter] old or older, by the app's clock. An image
/// already on screen stays: the phone keeps what it has loaded.
final photoLinkRenewalProvider = NotifierProvider<PhotoLinkRenewal, int>(
  PhotoLinkRenewal.new,
);

class PhotoLinkRenewal extends Notifier<int> {
  late DateTime _madeAt;

  @override
  int build() {
    _madeAt = ref.read(clockProvider).now();
    final life = AppLifecycleListener(onResume: _backInFront);
    ref.onDispose(life.dispose);
    return 0;
  }

  void _backInFront() {
    final now = ref.read(clockProvider).now();
    if (now.difference(_madeAt) < photoLinkRenewAfter) return;
    _madeAt = now;
    state++;
  }
}
