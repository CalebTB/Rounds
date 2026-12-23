import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/state/bring_providers.dart';
import 'bring_from_chat_sheet.dart';
import 'plan_reading.dart';
import 'plan_source.dart';
import 'plan_start.dart';

/// Opens Add to bring list's sheet (V2BringFromChat), filled in from the
/// message (Chat piece 4, Builds 3), over the chat (Motion 10). Part B's.
///
/// Its title is "Add to the bring list", with "From your message …" or
/// "From Priya's message …" under it, quoting the words. Only an event's
/// chat has a bring list; from any other it opens nothing.
///
/// The list is read again as it opens, since the open chat may have held
/// it a while: the switch goes by what you bring now.
class StartBring implements PlanStart {
  const StartBring();

  @override
  bool get ready => true;

  @override
  Future<bool> start(
    BuildContext context,
    PlanSource source,
    PlanReading reading,
  ) async {
    final eventId = source.room.eventId;
    if (eventId == null) return false;
    ProviderScope.containerOf(context).invalidate(bringListProvider(eventId));
    final words = AppLocalizations.of(context);
    final made = await showAppSheet<bool>(
      context: context,
      title: words.chatBringTitle,
      subtitle: switch (source.authorName) {
        null => words.chatBringFromYours(source.text),
        final name => words.chatBringFromTheirs(name, source.text),
      },
      onBg: true,
      builder: (_) => BringFromChatSheet(
        source: source,
        eventId: eventId,
        item: reading.bringItem ?? '',
      ),
    );
    return made ?? false;
  }
}
