import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'share_plus_sheet.dart';
import 'share_sheet.dart';

/// What every feature shares through.
final shareSheetProvider = Provider<ShareSheet>(
  (ref) => const SharePlusSheet(),
);
