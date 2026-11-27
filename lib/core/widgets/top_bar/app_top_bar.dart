import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../brand/brand_lockup.dart';
import 'top_bar_back.dart';
import 'top_bar_text_button.dart';

enum _Form { home, tabRoot, pushed, form }

/// The bar at the top of every screen, in its four forms (TopBar README):
/// at least `top-bar` tall, under the status bar, on `bg` with no line.
///
/// Actions are icon buttons (`AppIconButton`), or the avatar on Home.
/// Each button's tap target already spaces the circles `space-2` apart.
/// The bar doesn't scroll away; put it above the screen's scroll view.
class AppTopBar extends StatelessWidget {
  /// Home: the mark and the wordmark on the left; notifications, new event
  /// and your avatar on the right. The large title goes under the bar.
  const AppTopBar.home({super.key, this.actions = const []})
    : assert(actions.length <= 3),
      _form = _Form.home,
      title = null,
      onBack = null,
      onCancel = null,
      actionLabel = null,
      onAction = null;

  /// Events, Crew and Money: the large title on the left and one or two
  /// icon buttons on the right.
  const AppTopBar.tabRoot({
    super.key,
    required String this.title,
    this.actions = const [],
  }) : assert(actions.length <= 2),
       _form = _Form.tabRoot,
       onBack = null,
       onCancel = null,
       actionLabel = null,
       onAction = null;

  /// A pushed screen: back with the parent screen's title, up to two icon
  /// buttons. The screen's own `title-1` goes under the bar.
  const AppTopBar.pushed({
    super.key,
    required String parentTitle,
    required VoidCallback this.onBack,
    this.actions = const [],
  }) : assert(actions.length <= 2),
       title = parentTitle,
       _form = _Form.pushed,
       onCancel = null,
       actionLabel = null,
       onAction = null;

  /// A form or sheet: Cancel, the title in the middle, and the confirming
  /// action. A null [onAction] shows it `text-subtle` until the form can be
  /// saved.
  const AppTopBar.form({
    super.key,
    required String this.title,
    required VoidCallback this.onCancel,
    required String this.actionLabel,
    required this.onAction,
  }) : _form = _Form.form,
       actions = const [],
       onBack = null;

  final _Form _form;
  final String? title;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final VoidCallback? onCancel;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBar),
            child: _row(context, c),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, AppColors c) {
    switch (_form) {
      case _Form.home:
        return _withActions(
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.space1),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: BrandLockup(ground: c.bg),
            ),
          ),
        );
      case _Form.tabRoot:
        return _withActions(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Semantics(
              header: true,
              child: Text(
                title!,
                style: AppTextStyles.largeTitle.copyWith(color: c.text),
              ),
            ),
          ),
        );
      case _Form.pushed:
        return _withActions(
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TopBarBack(parent: title!, onBack: onBack!),
          ),
        );
      case _Form.form:
        return Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TopBarTextButton.cancel(
                  label: AppLocalizations.of(context).topBarCancel,
                  onTap: onCancel,
                ),
              ),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headline.copyWith(color: c.text),
                ),
              ),
            ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TopBarTextButton.confirm(
                  label: actionLabel!,
                  onTap: onAction,
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _withActions(Widget lead) {
    return Row(
      spacing: AppSpacing.space3,
      children: [
        Expanded(child: lead),
        if (actions.isNotEmpty)
          Row(mainAxisSize: MainAxisSize.min, children: actions),
      ],
    );
  }
}
