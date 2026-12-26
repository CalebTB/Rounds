import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/top_bar/top_bar_back_arrow.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'event_pages_controller.dart';
import 'event_pages_layout.dart';

/// The top bar of an event with two pages (Motion 60 · Details and
/// Photos): the pushed screen's bar, back with the tab's name and More,
/// until the heading has folded away under it. Then "the small name and +
/// fade in" (V2PhotosScrolled): the bare back chevron, the event's name in
/// the middle in `headline`, and on Photos a "+" that adds photos, with
/// More still beside it. The two bars change with the fast crossfade, and
/// the bar is always as tall as the taller of them.
class EventPagesBar extends StatelessWidget {
  const EventPagesBar({
    super.key,
    required this.controller,
    required this.parentTitle,
    required this.onBack,
    required this.title,
    this.more,
    this.onAdd,
  });

  final EventPagesController controller;

  /// The screen back goes to.
  final String parentTitle;
  final VoidCallback onBack;

  /// The event's name; null until the event is read.
  final String? title;

  /// The More button, while the event has one.
  final Widget? more;

  /// Opens Add photos; null while this person can't add any.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final plan = MotionPlan.fade;
    return ValueListenableBuilder(
      valueListenable: controller.folded,
      builder: (context, folded, _) => KeptTween<double>(
        tween: Tween(end: folded ? 1 : 0),
        duration: plan.duration,
        curve: plan.curve,
        // Both faces are always laid out, so the bar is as tall as the
        // taller one and the page under it never jumps as they change.
        builder: (context, shown, _) => ColoredBox(
          color: context.colors.bg,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              EventPagesSlot(
                shown: shown < 1,
                child: Opacity(
                  opacity: 1 - shown,
                  child: AppTopBar.pushed(
                    parentTitle: parentTitle,
                    onBack: onBack,
                    actions: [?more],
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
                return Row(
                  children: [
                    // As wide as the buttons across from it, so the name
                    // sits in the middle of the bar.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth:
                            AppSizes.tapMin *
                            (actions.isEmpty ? 1 : actions.length),
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TopBarBackArrow(
                          onBack: onBack,
                          parent: parentTitle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          // Two lines, so a short name is whole at the
                          // largest text; the heading has all of a long
                          // one.
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.headline.copyWith(color: c.text),
                        ),
                      ),
                    ),
                    if (actions.isEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: AppSizes.tapMin,
                        ),
                      )
                    else
                      ...actions,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
