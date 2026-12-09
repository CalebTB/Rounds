import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/links/event_links.dart';
import '../../core/share/share_providers.dart';
import '../../core/theme/timing.dart';
import '../../l10n/generated/app_localizations.dart';
import 'one_offs_providers.dart';

/// Opens the phone's own share sheet with the one-off's guest link (Sprint
/// 17, V2CreateOneOff's "Create and share the link"): "You're invited to
/// Sam's 30th. Answer here: <link>". Completes once the sheet closes.
///
/// When the link can't be read, nothing opens: the host's Guests tab has
/// the link to share again.
Future<void> shareOneOffLink(
  WidgetRef ref, {
  required String eventId,
  required String title,
  required AppLocalizations strings,
}) async {
  final String code;
  try {
    code = await ref
        .read(oneOffsRepositoryProvider)
        .eventLink(eventId)
        .timeout(LoadingTiming.giveUpAfter);
  } catch (_) {
    return;
  }
  final link = EventLinks.build(code).toString();
  try {
    await ref
        .read(shareSheetProvider)
        .shareText(strings.oneOffShareMessage(title, link));
  } catch (_) {
    // The sheet didn't open: the Guests tab shares it again.
  }
}
