import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_any_emoji.dart';
import 'chat_bubble.dart';
import 'chat_emoji_keyboard.dart';
import 'chat_emoji_picking.dart';
import 'chat_hold_actions.dart';
import 'chat_hold_layout.dart';
import 'chat_hold_timing.dart';
import 'chat_reaction.dart';
import 'chat_reaction_row.dart';
import 'chat_room.dart';
import 'chat_thread_controller.dart';

/// The held message, and what its hold menu does. Each action closes the
/// menu first.
@immutable
class ChatHeld {
  const ChatHeld({
    required this.room,
    required this.body,
    required this.own,
    required this.tail,
    required this.senderName,
    required this.senderColor,
    required this.senderId,
    required this.mine,
    required this.onReact,
    required this.onEmoji,
    required this.onReply,
    required this.onCopy,
    required this.onDelete,
    required this.onReport,
    this.messageTop,
    this.card,
    this.onCloseCard,
    this.plan = const [],
  });

  /// The chat the message is in: its group's Rounds+ decides whether the
  /// row has the seventh spot (`chatAnyEmojiProvider`).
  final ChatRoom room;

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

  /// An emoji was picked from the keyboard behind the seventh spot, which
  /// sat at [from] on the screen (null when it can't be told).
  final void Function(EmojiReaction emoji, Rect? from) onEmoji;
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
/// [opening] runs Motion 38 ([moves], [timing]): the chat dims and blurs,
/// the message lifts to `liftScale`, the menu rises `space-2` and the row
/// pops (`ChatReactionRow`). With [moves] false nothing lifts, rises or
/// pops, for the crossfade the route runs.
///
/// Where the chat's group has Rounds+ the row ends with a seventh spot
/// (limits-1, Builds 3, V2ReactMore), which comes and goes as Rounds+
/// does, while the menu is open too. Tapping it opens the phone's emoji
/// keyboard, or on Android Google's picker as a panel (Motion 74,
/// V2EmojiPick, V2EmojiPickDroid): the actions fade away, and the message
/// and its row lift only as far as they must to stay clear of it. An
/// emoji picked goes to `ChatHeld.onEmoji`; a letter sends nothing and
/// says so under the message (V2EmojiLetters). The six still work.
class ChatHoldMenu extends ConsumerStatefulWidget {
  const ChatHoldMenu({
    super.key,
    required this.held,
    required this.timing,
    required this.opening,
    required this.moves,
    required this.onClose,
  });

  final ChatHeld held;
  final ChatHoldTiming timing;
  final Animation<double> opening;
  final bool moves;
  final VoidCallback onClose;

  @override
  ConsumerState<ChatHoldMenu> createState() => _ChatHoldMenuState();
}

class _ChatHoldMenuState extends ConsumerState<ChatHoldMenu>
    with TickerProviderStateMixin {
  late final ChatEmojiPicking _picking = ChatEmojiPicking(
    keyboard: ref.read(emojiKeyboardProvider),
    vsync: this,
    moves: widget.moves,
    onEmoji: _picked,
  )..addListener(_changed);

  /// On the seventh spot, so an emoji picked flies from where it sits.
  final _spot = GlobalKey();

  ChatHeld get held => widget.held;
  Animation<double> get opening => widget.opening;
  bool get moves => widget.moves;

  void _changed() => setState(() {});

  void _picked(EmojiReaction emoji) {
    final box = _spot.currentContext?.findRenderObject();
    held.onEmoji(
      emoji,
      box is RenderBox && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null,
    );
  }

  @override
  void dispose() {
    _picking
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final canReact = ref.watch(chatCanReactProvider);
    final groupId = ref.watch(chatGroupIdProvider(held.room));
    final more = ref.watch(chatAnyEmojiProvider(held.room));
    // Rounds+ ended with the keyboard open: the spot goes, and so does it.
    ref.listen(chatAnyEmojiProvider(held.room), (_, now) {
      if (!now) _picking.stop();
    });
    // The connection went with the keyboard open: an emoji picked now
    // would be dropped without a word, so the keyboard is put away and the
    // row says why.
    ref.listen(chatCanReactProvider, (_, now) {
      if (!now) _picking.stop();
    });
    final start = !held.atEnd;
    final from =
        (start
                ? AlignmentDirectional.bottomStart
                : AlignmentDirectional.bottomEnd)
            .resolve(Directionality.of(context));
    final dim = opening.drive(CurveTween(curve: widget.timing.row));
    final picker = _picking.keyboard.picker;
    final menu = Semantics(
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
            onTap: widget.onClose,
            child: SafeArea(
              child: AnimatedBuilder(
                animation: _picking.runs,
                // The menu's own context: the message's place is
                // measured from outside the safe area.
                builder: (_, _) => held.messageTop == null
                    ? _middle(context, canReact, more, from, words)
                    : _inPlace(context, canReact, more, from, words),
              ),
            ),
          ),
          if (picker != null) _panel(context, picker),
        ],
      ),
    );
    if (groupId == null) return menu;
    return WhileShown(listen: liveGroupLimitsProvider(groupId), child: menu);
  }

  /// How tall the picker's panel stands, where Rounds draws one: over the
  /// phone's own bottom inset, and never most of a short screen.
  double get _panelHeight {
    if (_picking.keyboard.picker == null) return 0;
    final media = MediaQuery.of(context);
    return math.min(
      ChatReactionAmounts.pickerHeight + media.viewPadding.bottom,
      media.size.height * ChatReactionAmounts.pickerMaxShare,
    );
  }

  /// How far the panel has risen, from 0 to 1. With Reduce Motion on it
  /// doesn't rise: it is there, fading in.
  double get _risen {
    if (!moves) return _picking.open ? 1 : 0;
    return AppEasing.easeGlide.transform(_picking.rise.value);
  }

  /// The room the keyboard or the picker takes from the menu's own space
  /// while an emoji is picked, with `pickerGap` over it. Measured from the
  /// screen's own insets, outside the menu's safe area.
  double get _keep {
    if (!_picking.open && _picking.rise.isDismissed) return 0;
    final media = MediaQuery.of(context);
    final taken = math.max(media.viewInsets.bottom, _panelHeight * _risen);
    final past = taken - media.padding.bottom - AppSpacing.space2;
    return math.max(0, past) + math.min(taken, ChatReactionAmounts.pickerGap);
  }

  /// Google's picker, rising from the bottom edge on a `surface` panel
  /// (V2EmojiPickDroid). A touch on it is its own, and never closes the
  /// menu.
  Widget _panel(BuildContext context, Widget picker) => AnimatedBuilder(
    animation: _picking.rise,
    builder: (context, _) {
      if (!_picking.open && _picking.rise.isDismissed) {
        return const SizedBox.shrink();
      }
      final panel = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ColoredBox(color: context.colors.surface, child: picker),
      );
      return Align(
        alignment: Alignment.bottomCenter,
        child: SizedBox(
          width: double.infinity,
          height: _panelHeight,
          child: moves
              ? FractionalTranslation(
                  translation: Offset(0, 1 - _risen),
                  child: panel,
                )
              : FadeTransition(
                  opacity: _picking.rise.drive(
                    CurveTween(curve: MotionPlan.fade.curve),
                  ),
                  child: panel,
                ),
        ),
      );
    },
  );

  /// The menu around the message, where it sits in the thread.
  Widget _inPlace(
    BuildContext context,
    bool canReact,
    bool more,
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
              keep: _keep,
              hinted: _picking.hint.value,
            ),
            children: [
              LayoutId(
                id: ChatHoldPiece.reactions,
                child: _reactions(context, canReact, more, from, words),
              ),
              LayoutId(
                id: ChatHoldPiece.message,
                child: LayoutBuilder(
                  builder: (context, room) =>
                      SingleChildScrollView(child: _lifted(room.maxWidth)),
                ),
              ),
              LayoutId(id: ChatHoldPiece.actions, child: _actions()),
              if (_picking.letter)
                LayoutId(id: ChatHoldPiece.hint, child: _letterHint(words)),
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
    bool more,
    Alignment from,
    AppLocalizations words,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: _keep),
      child: LayoutBuilder(
        builder: (context, room) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: room.maxHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.contentMax,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space4,
                    vertical: AppSpacing.space2,
                  ),
                  child: _column(context, canReact, more, from, words),
                ),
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
    bool more,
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
          _reactions(context, canReact, more, from, words),
          _lifted(room.maxWidth),
          if (!_picking.open)
            _actions()
          else if (_picking.letter)
            _letterHint(words),
        ],
      ),
    );
  }

  /// The reactions, and offline the line that says why they're dim.
  Widget _reactions(
    BuildContext context,
    bool canReact,
    bool more,
    Alignment from,
    AppLocalizations words,
  ) {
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
          more: more,
          picking: _picking.open,
          onMore: _picking.start,
          spotKey: _spot,
          timing: widget.timing,
          opening: opening,
          moves: moves,
          from: from,
        ),
        if (!canReact) _HoldNote(words.chatReactOffline, floats: false),
      ],
    );
  }

  /// "That's a letter. Tap ☺ on your keyboard for emoji.", fading in
  /// under the message, and read out as it comes.
  Widget _letterHint(AppLocalizations words) => FadeTransition(
    opacity: _picking.hint.drive(CurveTween(curve: AppEasing.easeSettle)),
    child: Semantics(
      liveRegion: true,
      child: _HoldNote(words.chatEmojiLetterHint, floats: true),
    ),
  );

  /// Reply, Copy, the plan group, and Report or Delete, rising into
  /// place; fading away, and out of reach, while an emoji is picked.
  Widget _actions() => IgnorePointer(
    ignoring: _picking.open,
    child: ExcludeSemantics(
      excluding: _picking.open,
      child: FadeTransition(
        opacity: ReverseAnimation(
          _picking.shift,
        ).drive(CurveTween(curve: AppEasing.easeSettle)),
        child: _rises(
          ChatHoldActions(
            own: held.own,
            onReply: held.onReply,
            onCopy: held.onCopy,
            onCloseCard: held.onCloseCard,
            onDelete: held.onDelete,
            onReport: held.onReport,
            plan: held.plan,
          ),
        ),
      ),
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
                  widget.timing.row.begin,
                  widget.timing.row.end,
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
          widget.timing.row.begin,
          widget.timing.row.end,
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

/// A line of words on the hold menu: a `surface` pill in `footnote`,
/// `text-muted`. The line about letters [floats] on `shadow-float`
/// (V2EmojiLetters); the offline line lies flat (V2ChatHold).
class _HoldNote extends StatelessWidget {
  const _HoldNote(this.words, {required this.floats});

  final String words;
  final bool floats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusPill),
        ),
        boxShadow: floats ? context.shadows.shadowFloat : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space3,
          vertical: AppSpacing.space1,
        ),
        child: Text(
          words,
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
      ),
    );
  }
}
