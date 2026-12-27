import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../chat_plan/plan_hold.dart';
import '../chat_plan/plan_land_glow.dart';
import '../chat_plan/plan_source.dart';
import 'chat_delete_flow.dart';
import 'chat_emoji_flight.dart';
import 'chat_hold_menu.dart';
import 'chat_hold_route.dart';
import 'chat_message.dart';
import 'chat_reacting.dart';
import 'chat_reaction_badges.dart';
import 'chat_report_flow.dart';
import 'chat_thread_view.dart';
import 'chat_who_reacted_sheet.dart';

/// Wraps one sent text message's bubble in the thread (chat piece 1),
/// with its reactions under it (`ChatReactionBadges`).
///
/// Holding it, for the phone's own long-press time, opens the hold menu
/// (`showChatHoldMenu`): the six reactions, and where the chat's group
/// has Rounds+ a seventh spot for any emoji (limits-1), Reply, Copy, and
/// Report on a
/// friend's message or Delete on your [own]. Delete and Report ask first
/// (MvpChatDelete, MvpChatReport), make the call, and tell the thread
/// through [onDeleted] or [onReported] so it reads again. Copy puts the
/// words on the phone's clipboard and says so. Reply hands the message to
/// [onReply].
///
/// A double tap gives it Like (Motion 39); offline it does nothing. A
/// card takes no double tap: its rows take taps.
/// Tapping a badge opens Who reacted.
///
/// A crew chat's headcount (Chat piece 2, Builds 19) is held the same way,
/// with [card] lifted in place of a bubble: reactions and Reply, Close for
/// whoever asked while it is open ([onCloseCard]), Delete for whoever
/// asked, Report for everyone else, and no Copy.
///
/// Chat piece 4: a text message's menu adds its plan group (`PlanHold`,
/// V2ChatHoldPlan), and once a plan made from it lands, it glows once
/// (Motion 45, `PlanLandGlow`).
///
/// Grey lines, a kind this build can't show, reported messages, and
/// waiting and failed ones are never wrapped: the thread passes only sent
/// text messages, so they have no hold menu and take no reaction.
class ChatHeldMessage extends StatelessWidget {
  const ChatHeldMessage({
    super.key,
    required this.room,
    required this.message,
    required this.own,
    required this.tail,
    required this.viewerId,
    required this.senderOf,
    required this.onDeleted,
    required this.onReported,
    required this.onReply,
    required this.child,
    this.card,
    this.onCloseCard,
  });

  /// The chat the message is in.
  final ChatRoom room;

  /// The sent text message the bubble shows.
  final ChatMessage message;

  /// Whether the signed-in person ([viewerId]) wrote it.
  final bool own;

  /// Whether it ends its run, for the lifted bubble's corner.
  final bool tail;
  final String? viewerId;

  /// Names and faces, as the thread shows them.
  final ChatSender Function(String personId) senderOf;

  /// After Delete went through: the message is gone for everyone.
  final VoidCallback onDeleted;

  /// After Report went through: the message is hidden for the reporter.
  final VoidCallback onReported;

  /// Reply was picked on the message.
  final ValueChanged<ChatMessage> onReply;

  /// The bubble.
  final Widget child;

  /// For a card: what the hold menu lifts, in place of a bubble.
  final Widget? card;

  /// For a card its asker holds while it is open: Close.
  final VoidCallback? onCloseCard;

  /// Whether it sits at the end of the thread: your own bubble. A card
  /// spans the thread.
  bool get _atEnd => own && card == null;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _atEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => unawaited(_hold(context)),
          // Not on a card: its rows take taps, which a double tap would
          // hold back.
          onDoubleTap: card != null
              ? null
              : () => unawaited(
                  ChatReacting.of(
                    context,
                    room,
                  ).like(context, message, viewerId),
                ),
          child: card != null
              ? child
              : PlanLandGlow(
                  messageId: message.id,
                  own: own,
                  tail: tail,
                  child: child,
                ),
        ),
        ChatReactionBadges(
          reactions: message.reactions,
          viewerId: viewerId,
          end: _atEnd,
          onTap: (_) => unawaited(
            showChatWhoReacted(
              context,
              room: room,
              message: message,
              own: own,
              viewerId: viewerId,
              senderOf: senderOf,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _hold(BuildContext context) {
    final sender = senderOf(message.authorId ?? '');
    final reacting = ChatReacting.of(context, room);
    final box = context.findRenderObject();
    final messageTop = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero).dy
        : null;
    return showChatHoldMenu(
      context,
      ChatHeld(
        room: room,
        body: message.body,
        own: own,
        tail: tail,
        senderName: sender.name,
        senderColor: sender.color,
        senderId: message.authorId ?? '',
        mine: message.reactions.of(viewerId),
        messageTop: messageTop,
        onReact: (reaction) =>
            unawaited(reacting.pick(context, message, reaction, viewerId)),
        onEmoji: (emoji, from) => unawaited(_land(context, emoji, from)),
        onReply: () => onReply(message),
        onCopy: card == null ? () => unawaited(_copy(context)) : null,
        card: card,
        onCloseCard: onCloseCard,
        plan: card != null
            ? const []
            : PlanHold.items(
                context,
                PlanSource.of(
                  message,
                  viewerId: viewerId,
                  authorName: sender.name,
                ),
              ),
        onDelete: () => unawaited(
          askAndDeleteChatMessage(
            context,
            room: room,
            messageId: message.id,
            onDeleted: onDeleted,
          ),
        ),
        onReport: () => unawaited(
          askAndReportChatMessage(
            context,
            room: room,
            messageId: message.id,
            senderName: sender.name,
            onReported: onReported,
            onGone: onDeleted,
          ),
        ),
      ),
    );
  }

  /// An emoji picked from the keyboard (limits-1, Motion 74): it flies
  /// from the slot at [from] to its place under the bubble, and is given
  /// as it lands, so its badge pops there. With Reduce Motion on, or no
  /// place to fly from, it is given at once.
  Future<void> _land(
    BuildContext context,
    EmojiReaction emoji,
    Rect? from,
  ) async {
    final reacting = ChatReacting.of(context, room);
    final box = context.findRenderObject();
    if (from != null &&
        box is RenderBox &&
        box.hasSize &&
        !ReduceMotion.isOn(context)) {
      // Where a first badge sits: on the bubble's lower edge, at its side.
      const inset = AppSpacing.space2 + AppSizes.chipSm / 2;
      final place = _atEnd
          ? box.size.bottomRight(const Offset(-inset, 0))
          : box.size.bottomLeft(const Offset(inset, 0));
      await flyChatEmoji(
        context,
        emoji: emoji.emoji,
        from: from,
        to: box.localToGlobal(place),
      );
    }
    // Given even if this row left the thread while the emoji flew, as
    // when the list moves under the menu: only a failure's toast needs it.
    await reacting.give(context.mounted ? context : null, message, emoji);
  }

  Future<void> _copy(BuildContext context) async {
    final toasts = ToastHost.maybeOf(context);
    final copied = AppLocalizations.of(context).chatCopied;
    await Clipboard.setData(ClipboardData(text: message.body));
    toasts?.show(AppToastMessage.confirm(copied));
  }
}
