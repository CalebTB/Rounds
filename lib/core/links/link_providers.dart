import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'link_opener.dart';
import 'unavailable_link_opener.dart';

/// What every feature opens a link through.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const UnavailableLinkOpener(),
);
