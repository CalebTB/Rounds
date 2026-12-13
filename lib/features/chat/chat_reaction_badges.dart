import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_reaction.dart';
import 'chat_reaction_art.dart';
import 'chat_reaction_words.dart';

/// The reactions under a message, on the bubble's lower edge
/// (V2ChatReactions): one badge per reaction given, in the order each was
/// first given, on the sender's side, wrapping onto a second line when they
/// don't fit. Each is a `chip-sm` pill in `caption-strong` with its art at
/// `badgeArt` and, from 2, its count ("9+" past 9); the one [viewerId]
/// gave is `lavender`, the rest `surface`, each with an `outline` edge
/// and a `bg` ring that sets it clear of the bubble. Tapping one opens
/// Who reacted ([onTap]).
///
/// Motion 39: a reaction that wasn't there pops on, yours fades to
/// `lavender`, a count rolls to its new number, and one taken back
/// shrinks away. With Reduce Motion on each fades instead. The badges
/// that show when the message is first built are simply there.
class ChatReactionBadges extends StatefulWidget {
  const ChatReactionBadges({
    super.key,
    required this.reactions,
    required this.viewerId,
    required this.end,
    required this.onTap,
  });

  final ChatReactions reactions;
  final String? viewerId;

  /// True under your own message: the badges sit at its end.
  final bool end;
  final ValueChanged<ChatReaction> onTap;

  @override
  State<ChatReactionBadges> createState() => _ChatReactionBadgesState();
}

class _ChatReactionBadgesState extends State<ChatReactionBadges> {
  /// Every badge showing, with its last count: those given now, and those
  /// shrinking away ([_leaving]).
  final _counts = <ChatReaction, int>{};
  final _leaving = <ChatReaction>{};

  /// The badges that came after the first build, which pop on.
  final _fresh = <ChatReaction>{};

  /// The badges' order: as each was first given, a new one on the end;
  /// one shrinking away keeps its place.
  final _order = <ChatReaction>[];

  @override
  void initState() {
    super.initState();
    _counts.addAll(widget.reactions.counts);
    _order.addAll(widget.reactions.givenOrder);
  }

  @override
  void didUpdateWidget(ChatReactionBadges oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = widget.reactions.counts;
    for (final MapEntry(key: reaction, value: count) in now.entries) {
      if (!_counts.containsKey(reaction) || _leaving.contains(reaction)) {
        _fresh.add(reaction);
      }
      if (!_order.contains(reaction)) _order.add(reaction);
      _leaving.remove(reaction);
      _counts[reaction] = count;
    }
    for (final reaction in _counts.keys) {
      if (!now.containsKey(reaction)) _leaving.add(reaction);
    }
  }

  void _gone(ChatReaction reaction) {
    if (!mounted || !_leaving.contains(reaction)) return;
    setState(() {
      _leaving.remove(reaction);
      _counts.remove(reaction);
      _fresh.remove(reaction);
      _order.remove(reaction);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_counts.isEmpty) return const SizedBox.shrink();
    final words = AppLocalizations.of(context);
    final mine = widget.reactions.of(widget.viewerId);
    return Transform.translate(
      offset: const Offset(0, -ChatReactionAmounts.badgeOverlap),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        child: Wrap(
          alignment: widget.end ? WrapAlignment.end : WrapAlignment.start,
          spacing: AppSpacing.space1,
          runSpacing: AppSpacing.space1,
          children: [
            for (final reaction in _order)
              if (_counts[reaction] case final count?)
                _Badge(
                  key: ValueKey(reaction),
                  reaction: reaction,
                  count: count,
                  yours: reaction == mine && !_leaving.contains(reaction),
                  leaving: _leaving.contains(reaction),
                  popsIn: _fresh.contains(reaction),
                  label: words.chatReactionBadge(
                    reaction,
                    count,
                    yours: reaction == mine,
                  ),
                  shown: words.chatReactionCountShown(count),
                  onTap: () => widget.onTap(reaction),
                  onGone: () => _gone(reaction),
                ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatefulWidget {
  const _Badge({
    super.key,
    required this.reaction,
    required this.count,
    required this.yours,
    required this.leaving,
    required this.popsIn,
    required this.label,
    required this.shown,
    required this.onTap,
    required this.onGone,
  });

  final ChatReaction reaction;
  final int count;
  final bool yours;
  final bool leaving;
  final bool popsIn;

  /// What a screen reader hears, and the count as it shows.
  final String label;
  final String shown;
  final VoidCallback onTap;
  final VoidCallback onGone;

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with SingleTickerProviderStateMixin {
  late final AnimationController _on = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
    value: widget.popsIn ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.popsIn) _on.forward();
  }

  @override
  void didUpdateWidget(_Badge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.leaving && !oldWidget.leaving) {
      _on.reverse().whenCompleteOrCancel(() {
        if (mounted && widget.leaving) widget.onGone();
      });
    } else if (!widget.leaving && oldWidget.leaving) {
      _on.forward();
    }
  }

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final badge = Pressable(
      onTap: widget.leaving ? null : widget.onTap,
      semanticLabel: widget.label,
      child: KeptTween<Color?>(
        tween: ColorTween(end: widget.yours ? c.lavender : c.surface),
        duration: plan.duration,
        curve: plan.curve,
        builder: (context, ground, child) => DecoratedBox(
          decoration: BoxDecoration(
            color: ground,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.radiusPill),
            ),
            border: Border.all(color: c.outline),
            boxShadow: [BoxShadow(color: c.bg, spreadRadius: Hairlines.ring)],
          ),
          child: child,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  ChatReactionArt(
                    widget.reaction,
                    size: ChatReactionAmounts.badgeArt,
                  ),
                  if (widget.count > 1) _count(plan),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final Widget popping = plan.moves
        ? ScaleTransition(
            scale: CurvedAnimation(
              parent: _on,
              curve: AppEasing.easePop,
              reverseCurve: AppEasing.easeSettle,
            ),
            child: badge,
          )
        : badge;
    return TapSlop(
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _on, curve: AppEasing.easeSettle),
        child: popping,
      ),
    );
  }

  /// The count, rolling up to its new number as it changes.
  Widget _count(MotionPlan plan) => ClipRect(
    child: KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      transitionBuilder: (child, animation) {
        final faded = FadeTransition(opacity: animation, child: child);
        if (!plan.moves) return faded;
        final incoming = child.key == ValueKey(widget.shown);
        return SlideTransition(
          position: animation.drive(
            Tween(begin: Offset(0, incoming ? 1 : -1), end: Offset.zero),
          ),
          child: faded,
        );
      },
      child: Text(
        widget.shown,
        key: ValueKey(widget.shown),
        style: AppTextStyles.captionStrong.copyWith(color: context.colors.text),
      ),
    ),
  );
}
