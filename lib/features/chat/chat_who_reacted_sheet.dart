import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_message.dart';
import 'chat_quote.dart';
import 'chat_reacting.dart';
import 'chat_reaction_art.dart';
import 'chat_reaction_words.dart';
import 'chat_thread_controller.dart';
import 'chat_thread_view.dart';

/// Opens Who reacted for [message] (V2ChatWhoReacted) in a Rounds sheet,
/// which rises as Motion 10 draws it: "Reactions", the message it is
/// about, a filter for everyone ("All 4", when more than one reaction was
/// given) and one per reaction with its count, then the people, each with
/// their reaction at `whoArt`.
///
/// The list follows the thread as it changes. You come first, as "You"
/// with "Tap to take back": tapping your row takes yours back. Everyone
/// else follows by reaction, in the order the reactions were first given
/// (as the badges are), oldest first. A
/// blocked person's reactions never reach the phone, so they are never
/// listed or counted. Names and faces are the ones the thread already
/// knows ([senderOf]). Once nobody's reaction is left, the sheet closes.
Future<void> showChatWhoReacted(
  BuildContext context, {
  required String eventId,
  required ChatMessage message,
  required bool own,
  required String? viewerId,
  required ChatSender Function(String personId) senderOf,
}) {
  final words = AppLocalizations.of(context);
  final line = ChatQuoteShown(message).firstLine;
  return showAppSheet<void>(
    context: context,
    title: words.chatWhoReactedTitle,
    subtitle: own
        ? words.chatWhoReactedOnYours(line)
        : words.chatWhoReactedOn(senderOf(message.authorId ?? '').name, line),
    builder: (_) => _WhoReacted(
      eventId: eventId,
      message: message,
      viewerId: viewerId,
      senderOf: senderOf,
      reacting: ChatReacting.of(context, eventId),
    ),
  );
}

class _WhoReacted extends ConsumerStatefulWidget {
  const _WhoReacted({
    required this.eventId,
    required this.message,
    required this.viewerId,
    required this.senderOf,
    required this.reacting,
  });

  final String eventId;
  final ChatMessage message;
  final String? viewerId;
  final ChatSender Function(String personId) senderOf;
  final ChatReacting reacting;

  @override
  ConsumerState<_WhoReacted> createState() => _WhoReactedState();
}

class _WhoReactedState extends ConsumerState<_WhoReacted> {
  /// The reaction the list is filtered to; null for everyone.
  ChatReaction? _only;
  bool _closing = false;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context);
    final message =
        ref
            .watch(chatThreadProvider(widget.eventId))
            .thread
            ?.messages
            .where((shown) => shown.id == widget.message.id)
            .firstOrNull ??
        widget.message;
    final reactions = message.reactions;
    if (reactions.isEmpty) {
      _close();
      return const SizedBox.shrink();
    }
    final counts = reactions.counts;
    final several = counts.length > 1;
    final only = several && counts.containsKey(_only) ? _only : null;
    final picked = several ? only : counts.keys.single;
    final mine = reactions.of(widget.viewerId);
    final people = [
      if (mine != null && (picked == null || picked == mine))
        (id: widget.viewerId!, reaction: mine),
      for (final reaction in reactions.givenOrder)
        if (picked == null || picked == reaction)
          for (final MapEntry(key: id, value: given)
              in reactions.byPerson.entries)
            if (given == reaction && id != widget.viewerId)
              (id: id, reaction: given),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        Wrap(
          spacing: AppSpacing.space2,
          runSpacing: AppSpacing.space2,
          children: [
            if (several)
              _Filter(
                label: words.chatWhoReactedAllLabel(reactions.byPerson.length),
                picked: picked == null,
                onTap: () => setState(() => _only = null),
                child: Text(words.chatWhoReactedAll(reactions.byPerson.length)),
              ),
            for (final reaction in reactions.givenOrder)
              if (counts[reaction] case final count?)
                _Filter(
                  label: words.chatReactionBadge(reaction, count, yours: false),
                  picked: picked == reaction,
                  onTap: () => setState(() => _only = reaction),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.space1,
                    children: [
                      ChatReactionArt(
                        reaction,
                        size: ChatReactionAmounts.badgeArt,
                      ),
                      Text(words.chatReactionCount(count)),
                    ],
                  ),
                ),
          ],
        ),
        AppListGroup(
          children: [
            for (final (:id, :reaction) in people)
              _person(context, words, message, id, reaction),
          ],
        ),
      ],
    );
  }

  Widget _person(
    BuildContext context,
    AppLocalizations words,
    ChatMessage message,
    String id,
    ChatReaction reaction,
  ) {
    final sender = widget.senderOf(id);
    final yours = id == widget.viewerId;
    final art = Semantics(
      label: words.chatReactionName(reaction),
      child: ChatReactionArt(reaction, size: ChatReactionAmounts.whoArt),
    );
    return AppListRow(
      key: ValueKey(id),
      title: yours ? words.chatYou : sender.name,
      subtitle: yours ? words.chatWhoReactedTakeBack : null,
      leading: AppAvatar(name: sender.name, color: sender.color, personId: id),
      trailing: yours ? null : art,
      inPlaceOfChevron: yours ? art : null,
      onTap: yours ? () => widget.reacting.takeBack(context, message) : null,
    );
  }

  /// Closes the sheet once, after this frame: nobody's reaction is left.
  void _close() {
    if (_closing) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }
}

/// One of Who reacted's filters (V2ChatWhoReacted): a `tap-min` pill in
/// `label`, `plum` with `on-plum` words when [picked], `fill` otherwise.
class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.picked,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool picked;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      selected: picked,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: picked ? c.plum : c.fill,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusPill),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            child: Center(
              widthFactor: 1,
              child: ExcludeSemantics(
                child: DefaultTextStyle.merge(
                  style: AppTextStyles.label.copyWith(
                    color: picked ? c.onPlum : c.text,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
