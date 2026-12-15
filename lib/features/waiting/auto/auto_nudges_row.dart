import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'auto_nudges_providers.dart';
import 'auto_nudges_sheet.dart';
import 'auto_nudges_words.dart';

/// The Automatic nudges row on Who hasn't (V2NudgeWho, V2NudgeAuto), for
/// the host: a group of one row on `surface`, the bell on its `bg` tile,
/// "Automatic nudges" over "Off. Rounds can ask for you." or what is on
/// ("On. Answers and payments, every 2 days at most."), and a chevron. A
/// tap opens the Automatic nudges sheet for [eventId], which [eventTitle]
/// names.
///
/// It reads and sets its own choices (`autoNudgesProvider`), so the screen
/// that holds it passes only the event. Until they are in the row has no
/// line and a tap does nothing; when they couldn't be read its line says
/// so and a tap reads them again.
class AutoNudgesRow extends ConsumerWidget {
  const AutoNudgesRow({
    super.key,
    required this.eventId,
    required this.eventTitle,
  });

  final String eventId;
  final String eventTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final read = ref.watch(autoNudgesProvider(eventId));
    final nudges = read.value;
    final failed = nudges == null && read.hasError && !read.isLoading;
    return AppListGroup(
      children: [
        AppListRow(
          title: strings.autoNudgesTitle,
          subtitle: nudges != null
              ? strings.autoNudgesLine(nudges)
              : failed
              ? strings.autoNudgesLoadFailed
              : null,
          leading: const AppRowIcon(AppIcons.bell),
          kind: AppListRowKind.setting,
          onTap: () {
            if (nudges != null) {
              showAutoNudgesSheet(
                context,
                eventId: eventId,
                eventTitle: eventTitle,
              );
            } else if (failed) {
              ref.invalidate(autoNudgesProvider(eventId));
            }
          },
        ),
      ],
    );
  }
}
