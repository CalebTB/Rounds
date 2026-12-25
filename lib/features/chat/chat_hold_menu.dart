import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_bubble.dart';
import 'chat_hold_actions.dart';
import 'chat_hold_layout.dart';
import 'chat_hold_timing.dart';
import 'chat_reaction.dart';
import 'chat_reaction_row.dart';
import 'chat_thread_controller.dart';

/// The held message, and what its hold menu does. Each action closes the
/// menu first.
@immutable
class ChatHeld {
  const ChatHeld({
    required this.body,
    required this.own,
    required this.tail,
    required this.senderName,
    required this.senderColor,
    required this.senderId,
    required this.mine,
    required this.onReact,
    required this.onReply,
    required this.onCopy,
    required this.onDelete,
    required this.onReport,
    this.messageTop,
    this.card,
    this.onCloseCard,
    this.plan = const [],
  });

  final String body;
  final bool own;

  /// Whether the bubble ends its run, with its corner.
  final bool tail;

  /// A friend's name, face colour and id, for the face beside the bubble.
  final String senderName;
  final AvatarColor senderColor;
  final String senderId;

  /// The reaction the signed-in person gave it, or null.
  final ChatReaction? mine;

  final ValueChanged<ChatReaction> onReact;
  final VoidCallback onReply;

  /// Null for a card, which has no words to copy (Builds 19).
  final VoidCallback? onCopy;
  final VoidCallback onDelete;
  final VoidCallback onReport;

  /// Where the message's top sits on the screen, so the menu opens around
  /// it there (`ChatHoldLayout`). Null opens it in the middle.
  final double? messageTop;

  /// A crew chat's card (Chat piece 2): lifted in place of a bubble, across
  /// the thread's width as it sits there, with the menu at its start.
  final Widget? card;

  /// Close, for a card whose asker holds it while it is open: a headcount,
  /// and from Part E a poll. Null leaves it out.
  final VoidCallback? onCloseCard;

  /// The message's plan actions (Chat piece 4, V2ChatHoldPlan), in a
  /// group of their own; none leaves the menu as it was.
  final List<ChatHoldItem> plan;

  /// Whether the menu sits at the end of the screen: your own message's
  /// side. A card spans the thread, so its menu sits at the start.
  bool get atEnd => own && card == null;
}

/// What the hold menu shows over the dimmed, blurred chat (V2ChatHold,
/// V2ChatHoldOwn): the six reactions, the held message lifted, and its
/// actions under it, at the side of the screen the message is on. The
/// message lifts where it sits in the thread (`ChatHoldLayout`, Caleb,
/// Dec 13); with no place given it sits in the middle of the screen's
/// height, and taller than the screen it scrolls. A tap anywhere else
/// closes it ([onClose]).
///
/// Offline the reaction row is dimmed and does nothing, with "You're
/// offline. Reactions come back when you are." under it
/// (`chatCanReactProvider`).
///
/// [opening] runs Motion 38 ([moves]): the chat dims and blurs, the
/// message lifts to `liftScale`, the menu rises `space-2` and the row pops
/// (`ChatReactionRow`). With [moves] false nothing lifts, rises or pops,
/// for the crossfade the route runs.
class ChatHoldMenu extends ConsumerWidget {
  const ChatHoldMenu({
    super.key,
    required this.held,
    required this.opening,
    required this.moves,
    required this.onClose,
  });

  final ChatHeld held;
  final Animation<double> opening;
  final bool moves;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final canReact = ref.watch(chatCanReactProvider);
    final start = !held.atEnd;
    final from =
        (start
                ? AlignmentDirectional.bottomStart
                : AlignmentDirectional.bottomEnd)
            .resolve(Directionality.of(context));
    final dim = opening.drive(CurveTween(curve: ChatHoldTiming.row));
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: words.chatMenuLabel,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: dim,
            builder: (context, _) => BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: ChatReactionAmounts.holdBlur * dim.value,
                sigmaY: ChatReactionAmounts.holdBlur * dim.value,
              ),
              child: ColoredBox(
                color: c.scrim.withValues(alpha: c.scrim.a * dim.value),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: SafeArea(
              child: held.messageTop == null
                  ? _middle(context, canReact, from, words)
                  : _inPlace(context, canReact, from, words),
            ),
          ),
        ],
      ),
    );
  }

  /// The menu around the message, where it sits in the thread.
  Widget _inPlace(
    BuildContext context,
    bool canReact,
    Alignment from,
    AppLocalizations words,
  ) {
    const gap = AppSpacing.space2;
    final top = held.messageTop! - MediaQuery.paddingOf(context).top - gap;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: gap,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
          child: CustomMultiChildLayout(
            delegate: ChatHoldLayout(
              messageTop: top,
              gap: gap,
              end: held.atEnd,
            ),
            children: [
              LayoutId(
                id: ChatHoldPiece.reactions,
                child: _reactions(context, canReact, from, words),
              ),
              LayoutId(
                id: ChatHoldPiece.message,
                child: LayoutBuilder(
                  builder: (context, room) =>
                      SingleChildScrollView(child: _lifted(room.maxWidth)),
                ),
              ),
              LayoutId(id: ChatHoldPiece.actions, child: _actions()),
            ],
          ),
        ),
      ),
    );
  }

  /// The menu in the middle of the screen's height, scrolling when taller.
  Widget _middle(
    BuildContext context,
    bool canReact,
    Alignment from,
    AppLocalizations words,
  ) {
    return LayoutBuilder(
      builder: (context, room) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: room.maxHeight),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space4,
                  vertical: AppSpacing.space2,
                ),
                child: _column(context, canReact, from, words),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _column(
    BuildContext context,
    bool canReact,
    Alignment from,
    AppLocalizations words,
  ) {
    return LayoutBuilder(
      builder: (context, room) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: held.atEnd
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: AppSpacing.space2,
        children: [
          _reactions(context, canReact, from, words),
          _lifted(room.maxWidth),
          _actions(),
        ],
      ),
    );
  }

  /// The six reactions, and offline the line that says why they're dim.
  Widget _reactions(
    BuildContext context,
    bool canReact,
    Alignment from,
    AppLocalizations words,
  ) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: held.atEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      spacing: AppSpacing.space2,
      children: [
        ChatReactionRow(
          mine: held.mine,
          enabled: canReact,
          onPick: held.onReact,
          opening: opening,
          moves: moves,
          from: from,
        ),
        if (!canReact)
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadii.radiusPill),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space3,
                vertical: AppSpacing.space1,
              ),
              child: Text(
                words.chatReactOffline,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
          ),
      ],
    );
  }

  /// Reply, Copy, the plan group, and Report or Delete, rising into place.
  Widget _actions() => _rises(
    ChatHoldActions(
      own: held.own,
      onReply: held.onReply,
      onCopy: held.onCopy,
      onCloseCard: held.onCloseCard,
      onDelete: held.onDelete,
      onReport: held.onReport,
      plan: held.plan,
    ),
  );

  /// The held message, lifted: at most `chatBubbleMaxShare` of the room,
  /// as in the thread, with a friend's face beside it.
  Widget _lifted(double width) {
    final card = held.card;
    Widget bubble = card != null
        ? SizedBox(width: width, child: card)
        : ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: width * ComponentAmounts.chatBubbleMaxShare,
            ),
            child: ChatBubble(
              body: held.body,
              own: held.own,
              tail: held.tail,
              lifted: true,
            ),
          );
    if (moves) {
      bubble = ScaleTransition(
        scale: opening
            .drive(
              CurveTween(
                curve: Interval(
                  ChatHoldTiming.row.begin,
                  ChatHoldTiming.row.end,
                  curve: AppEasing.easeSettle,
                ),
              ),
            )
            .drive(Tween(begin: 1, end: ChatReactionAmounts.liftScale)),
        child: bubble,
      );
    } else {
      bubble = Transform.scale(
        scale: ChatReactionAmounts.liftScale,
        child: bubble,
      );
    }
    if (held.own || card != null) return bubble;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpacing.space2,
      children: [
        AppAvatar(
          name: held.senderName,
          color: held.senderColor,
          personId: held.senderId,
        ),
        Flexible(child: bubble),
      ],
    );
  }

  /// The actions rising `space-2` into place as they fade in.
  Widget _rises(Widget child) {
    if (!moves) return child;
    final rise = opening.drive(
      CurveTween(
        curve: Interval(
          ChatHoldTiming.row.begin,
          ChatHoldTiming.row.end,
          curve: AppEasing.easeSettle,
        ),
      ),
    );
    return AnimatedBuilder(
      animation: rise,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, AppSpacing.space2 * (1 - rise.value)),
        child: Opacity(opacity: rise.value.clamp(0, 1), child: child),
      ),
    );
  }
}
