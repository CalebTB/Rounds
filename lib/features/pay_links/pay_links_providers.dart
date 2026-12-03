import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pay_links_ask_store.dart';
import 'prefs_pay_links_ask_store.dart';

/// Whether Add expense's pay links sheet has asked a person on this phone.
final payLinksAskStoreProvider = Provider<PayLinksAskStore>(
  (ref) => const PrefsPayLinksAskStore(),
);
