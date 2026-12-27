import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/top_bar/top_bar_back_arrow.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../cover/cover_bar.dart';
import 'event_pages_controller.dart';
import 'event_pages_layout.dart';

/// The top bar of an event with two pages (Motion 60 · Details and
/// Photos): the pushed screen's bar, back with the tab's name and More,
/// until the heading has folded away under it. Then "the small name and +
/// fade in" (V2PhotosScrolled): the bare back chevron, the event's name in
/// the middle in `headline` (under the buttons when a word of it is wider
/// than the room between them, at the largest text), and on Photos a "+"
/// that adds photos, with More still beside it. The two bars change with
/// the fast crossfade, and the bar is always as tall as the taller of
/// them.
///
/// Over a cover (photos-2; V2EventCoverUpcoming) it has no ground: back and
/// More are round `surface` buttons on the picture, until the cover has
/// folded away and the bar above is the folded one.
class EventPagesBar extends StatelessWidget {
  const EventPagesBar({
    super.key,
    required this.controller,
    required this.parentTitle,
    required this.onBack,
    required this.title,
    this.onMore,
    this.onAdd,
  });

  final EventPagesController controller;

  /// The screen back goes to.
  final String parentTitle;
  final VoidCallback onBack;

  /// The event's name; null until the event is read.
  final String? title;

  /// What More opens, while the event has it.
  final VoidCallback? onMore;

  /// Opens Add photos; null while this person can't add any.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final plan = MotionPlan.fade;
    final onMore = this.onMore;
    final more = onMore == null
        ? null
        : AppIconButton(
            icon: AppIcons.more,
            semanticLabel: AppLocalizations.of(context).eventMoreOptions,
            onPressed: onMore,
          );
    Widget fading(double to, Widget Function(double shown) builder) =>
        KeptTween<double>(
          tween: Tween(end: to),
          duration: plan.duration,
          curve: plan.curve,
          builder: (context, shown, _) => builder(shown),
        );
    return ListenableBuilder(
      listenable: Listenable.merge([controller.folded, controller]),
      builder: (context, _) => fading(
        controller.folded.value ? 1 : 0,
        (shown) => fading(
          controller.covered ? 1 : 0,
          // The faces are always laid out, so the bar is as tall as the
          // tallest one and the page under it never jumps as they change.
          (cover) => ColoredBox(
            color: context.colors.bg.withValues(alpha: 1 - (1 - shown) * cover),
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                EventPagesSlot(
                  shown: shown < 1 && cover < 1,
                  child: Opacity(
                    opacity: (1 - shown) * (1 - cover),
                    child: AppTopBar.pushed(
                      parentTitle: parentTitle,
                      onBack: onBack,
                      actions: [?more],
                    ),
                  ),
                ),
                if (cover > 0)
                  EventPagesSlot(
                    shown: shown < 1,
                    child: Opacity(
                      opacity: (1 - shown) * cover,
                      child: CoverBar(
                        parentTitle: parentTitle,
                        onBack: onBack,
                        onMore: onMore,
                      ),
                    ),
                  ),
                EventPagesSlot(
                  shown: shown > 0,
                  child: Opacity(
                    opacity: shown,
                    child: _FoldedBar(
                      controller: controller,
                      parentTitle: parentTitle,
                      onBack: onBack,
                      title: title ?? '',
                      more: more,
                      onAdd: onAdd,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoldedBar extends StatelessWidget {
  const _FoldedBar({
    required this.controller,
    required this.parentTitle,
    required this.onBack,
    required this.title,
    required this.more,
    required this.onAdd,
  });

  final EventPagesController controller;
  final String parentTitle;
  final VoidCallback onBack;
  final String title;
  final Widget? more;
  final VoidCallback? onAdd;

  static const _nameStyle = AppTextStyles.headline;

  /// The lines the name may take.
  static const _nameLines = 2;

  /// Whether every word of the name is whole in [room], at this text
  /// size.
  bool _wholeIn(BuildContext context, double room) {
    final painter = TextPainter(
      text: TextSpan(
        text: title,
        style: DefaultTextStyle.of(context).style.merge(_nameStyle),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final widest = painter.minIntrinsicWidth;
    painter.dispose();
    return widest <= room;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final add = onAdd;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBar),
            child: ValueListenableBuilder(
              valueListenable: controller.page,
              builder: (context, page, _) {
                final actions = [
                  if (add != null && page == EventPagesController.photos)
                    AppIconButton(
                      icon: AppIcons.plus,
                      semanticLabel: strings.photosEventAddPhotos,
                      onPressed: add,
                    ),
                  ?more,
                ];
                // As wide as the buttons across from it, so the name sits
                // in the middle of the bar.
                final side =
                    AppSizes.tapMin * (actions.isEmpty ? 1 : actions.length);
                final back = ConstrainedBox(
                  constraints: BoxConstraints(minWidth: side),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TopBarBackArrow(onBack: onBack, parent: parentTitle),
                  ),
                );
                final across = actions.isEmpty
                    ? [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: AppSizes.tapMin,
                          ),
                        ),
                      ]
                    : actions;
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final beside = _wholeIn(
                      context,
                      constraints.maxWidth - side - side,
                    );
                    final name = Semantics(
                      header: true,
                      child: Text(
                        title,
                        // Two lines, so a short name is whole at the
                        // largest text; the heading has all of a long
                        // one.
                        maxLines: _nameLines,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: _nameStyle.copyWith(color: c.text),
                      ),
                    );
                    if (beside) {
                      return Row(
                        children: [
                          back,
                          Expanded(child: name),
                          ...across,
                        ],
                      );
                    }
                    // A word wider than the room between the buttons, at
                    // the largest text: the name goes under them, across
                    // the bar, rather than break the word.
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [back, const Spacer(), ...across]),
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.space2,
                          ),
                          child: name,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
