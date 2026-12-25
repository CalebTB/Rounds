import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/chat_suggest_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../chat/chat_rows.dart';
import '../chat_plan/plan_landings.dart';
import '../chat_plan/plan_reader.dart';
import '../chat_plan/plan_starter.dart';
import '../events/events_providers.dart';
import 'suggest_actions.dart';
import 'suggest_chip_row.dart';
import 'suggest_offer.dart';
import 'suggest_starts.dart';

/// The place under your own message where piece 6's chips rise (Chat
/// piece 6, Builds 1; V2ChatSuggest, Motion 44). The thread puts one under
/// every message of yours, so a row keeps its place in the tree as it
/// sends; chips show only under your [newest] sent one, on the phone that
/// sent it, and never under a friend's.
///
/// A message offers chips when this slot saw it waiting to send and then
/// sent: so only on the phone that sent it, and only while the chat stays
/// open. Nothing is stored or sent anywhere to make a chip. Once it has
/// sent, the plan reader reads it, and the chips for what it found rise
/// `durationFast` after, as its row opens (Motion 44).
///
/// A plan made from the message through the hold menu clears its chips,
/// as Not now does (Caleb, Dec 15); one made through a chip leaves the
/// other chip.
class SuggestSlot extends ConsumerStatefulWidget {
  const SuggestSlot({super.key, required this.row, required this.newest});

  /// Your message: sent ([ChatTextRow.message]) or still waiting.
  final ChatTextRow row;

  /// Whether it is your newest sent message in the thread.
  final bool newest;

  @override
  ConsumerState<SuggestSlot> createState() => _SuggestSlotState();
}

class _SuggestSlotState extends ConsumerState<SuggestSlot> {
  late SuggestOffer _offer = SuggestOffer.watching(sentHere: widget.row.waits);

  /// Whether a chip's form is open, so a second tap opens nothing.
  bool _busy = false;

  late final PlanLandings _landings = ref.read(planLandingsProvider);

  @override
  void initState() {
    super.initState();
    _landings.addListener(_landed);
  }

  @override
  void dispose() {
    _landings.removeListener(_landed);
    super.dispose();
  }

  /// A plan was made from a message on this phone: through the hold menu
  /// when no chip of this slot's is busy, which clears the chips.
  void _landed() {
    final message = widget.row.message;
    if (_busy || message == null || !_offer.shows) return;
    if (_landings.made(message.id)) {
      setState(() => _offer = _offer.cleared());
    }
  }

  @override
  void didUpdateWidget(SuggestSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final row = widget.row;
    if (row.waits) _offer = _offer.sawWaiting();
    if (!widget.newest && oldWidget.newest) _offer = _offer.cleared();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.row.message;
    if (message != null && widget.newest && _offer.waitsToRead) {
      _offer = _read(message.body);
    }
    return Unfold(
      open: _offer.shows,
      openAfter: AppDurations.durationFast,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          top: ChatSuggestAmounts.rowGap,
        ),
        child: SuggestChipRow(
          actions: _offer.lastShown,
          onUse: _use,
          onNotNow: () => setState(() => _offer = _offer.cleared()),
        ),
      ),
    );
  }

  /// Reads [text] as it has just sent, for what to offer.
  SuggestOffer _read(String text) {
    final room = widget.row.message!.room;
    final now = ref.read(clockProvider).now();
    final zone = ref.read(phoneTimeZoneProvider);
    final eventId = room.eventId;
    final bringListOn =
        eventId != null &&
        (ref.read(eventDetailProvider(eventId)).value?.event.bringListOn ??
            false);
    final reading = PlanReader.read(text, now, zone);
    return _offer.read(
      reading,
      suggestedActions(
        text: text,
        reading: reading,
        room: room,
        bringListOn: bringListOn,
        ready: ref.read(suggestStartsProvider).ready,
        now: now,
        zone: zone,
      ),
    );
  }

  Future<void> _use(PlanAction action) async {
    final message = widget.row.message;
    final reading = _offer.reading;
    if (_busy || message == null || reading == null || !_offer.shows) return;
    _busy = true;
    final source = PlanSource.of(
      message,
      viewerId: widget.row.authorId,
      authorName: '',
    );
    final made = await ref
        .read(suggestStartsProvider)
        .start(context, action, source, reading);
    if (!mounted || !made) {
      _busy = false;
      return;
    }
    _landings.land(message.id);
    _busy = false;
    setState(() => _offer = _offer.used(action));
  }
}
