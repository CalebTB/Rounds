import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/state/bring_controller.dart';
import '../chat/chat_line.dart';
import '../chat/chat_rows.dart';
import 'made_line_land.dart';
import 'made_line_reading.dart';
import 'made_line_words.dart';

/// The grey line for a plan made from a message (Chat piece 4, Builds 7;
/// V2ChatMadeLines): "You added **chips** to the bring list", with what
/// was made in `caption-strong`, underlined in `lavender`, as the link
/// that opens it, under the message it came from. A bring item's or a
/// cost's page slides in over the chat, and Back returns to the chat as it
/// was left (Motion 52); the bring list is read again as it opens. It reads
/// the name from the thing itself, under its own access rules
/// (`madeLineReadingProvider`); someone who can't see it reads the line with no name and no link
/// ("Sam made an event"), as it does while the name is read.
///
/// On the phone that made it, it lands with Motion 45 (`MadeLineLand`).
class MadeLineText extends ConsumerWidget {
  const MadeLineText({super.key, required this.row, required this.viewerId});

  final ChatMadeRow row;

  /// The signed-in person: their own reads "You …".
  final String? viewerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = AppLocalizations.of(context);
    final c = context.colors;
    final line = row.line;
    final reading = ref
        .watch(madeLineReadingProvider(MadeLineKey.of(row)))
        .value;
    final zone = ref.watch(phoneTimeZoneProvider);
    final shown = madeLineWords(
      words,
      line,
      reading,
      viewerId: viewerId,
      zone: zone,
      today: zone.dayOf(ref.watch(clockProvider).now()),
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final style = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final link = shown.link;
    final text = link == null
        ? Text(shown.before, textAlign: TextAlign.center, style: style)
        : Text.rich(
            TextSpan(
              children: [
                TextSpan(text: shown.before),
                TextSpan(
                  text: link,
                  style: style.copyWith(
                    fontWeight: AppTextStyles.captionStrong.fontWeight,
                    color: c.text,
                    decoration: TextDecoration.underline,
                    decorationColor: c.lavender,
                  ),
                ),
                TextSpan(text: shown.after),
              ],
            ),
            textAlign: TextAlign.center,
            style: style,
          );
    return MadeLineLand(
      sourceId: line.sourceId,
      own: line.actorId != null && line.actorId == viewerId,
      child: reading == null
          ? text
          : Semantics(
              link: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _open(context, ref, reading),
                child: text,
              ),
            ),
    );
  }

  void _open(BuildContext context, WidgetRef ref, MadeLineReading reading) {
    if (!reading.overChat) {
      context.go(reading.opens(_tabRoot(context)));
      return;
    }
    // The open chat has held the list since the line first showed.
    if ((row.line.made, row.message.room.eventId) case (
      ChatMade.bring,
      final eventId?,
    )) {
      unawaited(ref.read(bringControllerProvider(eventId).notifier).catchUp());
    }
    // The chat is the router's top screen; a push leaves the router's `uri`
    // on the location under it.
    final chat = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.last.matchedLocation;
    unawaited(context.push(reading.opens(chat)));
  }

  /// The tab the chat sits over: its path up to the chat's own part, so
  /// what the line opens goes in that tab. Home when it can't tell.
  static String _tabRoot(BuildContext context) {
    final path = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.uri.path;
    for (final segment in [AppRoutes.chatSegment, AppRoutes.crewChatSegment]) {
      final at = path.indexOf('/$segment/');
      if (at > 0) return path.substring(0, at);
    }
    return AppRoutes.home;
  }
}
