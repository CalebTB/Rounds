import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/event_cover_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/answer_chip.dart';
import '../events/rsvp_response.dart';
import '../photos/cover/event_cover_card.dart';
import '../tour/tour_anchor.dart';
import 'home_answer_chip.dart';
import 'home_answer_controller.dart';
import 'home_reply_target.dart';
import 'home_rsvp_choices.dart';

/// An event's card on Home that can be answered in place (set 2's build
/// notes; Card README, "Event card that needs a reply"; Motion 5's Home
/// card): Up next, and each event under Coming up.
///
/// While the event waits on your answer, the three choices sit in the
/// card under its words (`AppChoice`, `tight`). Answering saves at once
/// and turns into a chip: the choices fold away on `easeSettle` in
/// `durationBase` while they fade in `durationFast` (`Unfold`), and your
/// answer's chip lands where Reply was: its pill pops in while its words
/// fade in at full size; a later change of answer recolours it
/// (`HomeAnswerChip`). Tapping that chip opens the choices again, and
/// tapping it once more folds them. With Reduce Motion on nothing grows:
/// the choices and the chip crossfade, fast. A save that fails puts the answer back and says so in
/// a problem toast with Retry (ErrorState README, "An action fails").
///
/// The whole card opens the event ([onOpen]); the choices and the chip
/// are their own targets (Card README). [body] builds what is above the
/// choices for the answer showing now and the chip to show. A screen
/// reader hears it as one button that opens the event, your answer among
/// its words, with "Change your RSVP" as its custom action once you have
/// answered; the choices are heard on their own. A cancelled event
/// ([answerable] false) has no choices and its body keeps its own chip.
///
/// Up next has its cover at its top while it has one (V2HomeUpNextCover,
/// `EventCoverCard`); under Coming up the cover is in the row, which
/// [body] draws.
///
/// The first plan on Home still waiting on you (`homeReplyTargetProvider`)
/// holds the tour's Reply stop round its choices (tour-1).
class HomeRsvpCard extends ConsumerStatefulWidget {
  const HomeRsvpCard({
    super.key,
    required this.eventId,
    required this.listed,
    required this.onOpen,
    required this.body,
    this.kind = AppCardKind.standard,
    this.answerable = true,
  });

  final String eventId;

  /// Your answer as the group's upcoming list has it.
  final RsvpResponse? listed;
  final VoidCallback onOpen;
  final Widget Function(BuildContext context, RsvpResponse? answer, Widget chip)
  body;

  /// Up next's is the hero; Coming up's are standard, with compact chips.
  final AppCardKind kind;
  final bool answerable;

  @override
  ConsumerState<HomeRsvpCard> createState() => _HomeRsvpCardState();
}

class _HomeRsvpCardState extends ConsumerState<HomeRsvpCard> {
  /// Whether the chip opened the choices again.
  bool _reopened = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final picked = ref.watch(homeAnswerProvider(widget.eventId));
    final answer = picked == null ? widget.listed : picked.response;
    final open = widget.answerable && (answer == null || _reopened);
    final hero = widget.kind == AppCardKind.hero;
    void toggle() => setState(() => _reopened = !_reopened);
    final canReopen = widget.answerable && answer != null;
    // Heard as a word of the card's; its tap is the card's custom action,
    // so the card stays one button that opens the event.
    final chip = Semantics(
      label: widget.answerable ? AnswerChip.wordFor(strings, answer) : null,
      child: ExcludeSemantics(
        child: HomeAnswerChip(
          answer: answer,
          compact: !hero,
          onTap: canReopen ? toggle : null,
        ),
      ),
    );
    final choices = HomeRsvpChoices(
      picked: answer,
      onPicked: (response) {
        setState(() => _reopened = false);
        _answer(
          widget.eventId,
          // The app's own container, which outlives this card,
          // so a Retry in a toast still works after it goes.
          ProviderScope.containerOf(context, listen: false),
          ToastHost.maybeOf(context),
          strings,
          response,
          listed: widget.listed,
        );
      },
    );
    final replyTarget = ref.watch(homeReplyTargetProvider) == widget.eventId;
    final inside = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            onTap: widget.onOpen,
            customSemanticsActions: canReopen
                ? {CustomSemanticsAction(label: strings.homeChangeRsvp): toggle}
                : null,
            child: widget.body(context, answer, chip),
          ),
        ),
        if (widget.answerable)
          Unfold(
            open: open,
            child: Padding(
              padding: EdgeInsets.only(
                top: hero ? AppSpacing.space4 : AppSpacing.space3,
              ),
              child: replyTarget
                  ? TourAnchor(id: TourAnchorId.homeReply, child: choices)
                  : choices,
            ),
          ),
      ],
    );
    return hero
        ? EventCoverCard(
            eventId: widget.eventId,
            height: EventCoverAmounts.upNext,
            kind: widget.kind,
            onTap: widget.onOpen,
            tapHeard: false,
            child: inside,
          )
        : AppCard(
            kind: widget.kind,
            onTap: widget.onOpen,
            tapHeard: false,
            child: inside,
          );
  }

  static Future<void> _answer(
    String eventId,
    ProviderContainer container,
    ToastController? toasts,
    AppLocalizations strings,
    RsvpResponse response, {
    required RsvpResponse? listed,
  }) async {
    final saved = await container
        .read(homeAnswerProvider(eventId).notifier)
        .pick(response, listed: listed);
    if (saved) return;
    toasts?.show(
      AppToastMessage.problem(
        strings.eventRsvpFailed,
        onRetry: () => _answer(
          eventId,
          container,
          toasts,
          strings,
          response,
          listed: listed,
        ),
      ),
    );
  }
}
