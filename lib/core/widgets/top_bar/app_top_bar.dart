import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../brand/brand_lockup.dart';
import '../steps/step_dots.dart';
import 'form_bar_row.dart';
import 'top_bar_back.dart';
import 'top_bar_back_arrow.dart';
import 'top_bar_text_button.dart';

enum _Form { home, tabRoot, pushed, form, steps, back, brand }

/// The bar at the top of every screen, in its four forms (TopBar README),
/// the setup steps' bar, and the sign-in screens' two bars:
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
      onAction = null,
      step = null,
      total = null;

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
       onAction = null,
       step = null,
       total = null;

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
       onAction = null,
       step = null,
       total = null;

  /// A form or sheet: Cancel, the title in the middle, and the confirming
  /// action. A null [onAction] shows it `text-subtle` until the form can be
  /// saved. With no [actionLabel] the right side is empty and the title
  /// stays in the middle, as MvpCreate draws it, its main button pinned
  /// at the bottom instead. At large text sizes the title goes under
  /// Cancel rather than break a word (`FormBarRow`).
  const AppTopBar.form({
    super.key,
    required String this.title,
    required VoidCallback this.onCancel,
    this.actionLabel,
    this.onAction,
  }) : _form = _Form.form,
       actions = const [],
       onBack = null,
       step = null,
       total = null;

  /// A setup step (MvpProfile, MvpGroup): the [StepDots] in the middle,
  /// and the bare back chevron on the left when [onBack] is given. [backTo]
  /// names where it goes, for the screen reader. No actions.
  const AppTopBar.steps({
    super.key,
    required int this.step,
    required int this.total,
    this.onBack,
    String? backTo,
  }) : _form = _Form.steps,
       title = backTo,
       actions = const [],
       onCancel = null,
       actionLabel = null,
       onAction = null;

  /// A sign-in step (MvpEmail, MvpLogin, MvpCode): the bare back chevron
  /// on the left, lined up with the screen's `space-6` margin, and nothing
  /// else. [backTo] names where it goes, for the screen reader.
  const AppTopBar.back({
    super.key,
    required VoidCallback this.onBack,
    String? backTo,
  }) : _form = _Form.back,
       title = backTo,
       actions = const [],
       onCancel = null,
       actionLabel = null,
       onAction = null,
       step = null,
       total = null;

  /// A screen of its own before anyone is signed in (MvpSysSignedOut): the
  /// mark and the wordmark in the middle, and nothing else.
  const AppTopBar.brand({super.key})
    : _form = _Form.brand,
      title = null,
      actions = const [],
      onBack = null,
      onCancel = null,
      actionLabel = null,
      onAction = null,
      step = null,
      total = null;

  final _Form _form;
  final String? title;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final VoidCallback? onCancel;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The current setup step, from 1, and how many there are.
  final int? step;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          // A setup or sign-in step's back target sits `space-3` in, so its
          // chevron lines up with the screen's `space-6` margin (MvpGroup,
          // MvpEmail).
          padding: EdgeInsets.symmetric(
            horizontal: _form == _Form.steps || _form == _Form.back
                ? AppSpacing.space3
                : AppSpacing.space4,
          ),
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
              // A tab's name, one word on one line. At the largest text on
              // a small phone it is wider than the room beside the
              // actions, so it shrinks to fit rather than break the word.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  title!,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.largeTitle.copyWith(color: c.text),
                ),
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
      case _Form.steps:
        final back = onBack;
        // The same room on both sides, so the dots sit in the middle.
        const side = BoxConstraints(minWidth: AppSizes.tapMin);
        return Row(
          children: [
            ConstrainedBox(
              constraints: side,
              child: back == null
                  ? null
                  : TopBarBackArrow(onBack: back, parent: title),
            ),
            Expanded(
              child: Center(
                child: StepDots(step: step!, total: total!),
              ),
            ),
            ConstrainedBox(constraints: side),
          ],
        );
      case _Form.back:
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: TopBarBackArrow(onBack: onBack!, parent: title),
        );
      case _Form.brand:
        return Center(child: BrandLockup(ground: c.bg));
      case _Form.form:
        final action = actionLabel;
        return FormBarRow(
          start: TopBarTextButton.cancel(
            label: AppLocalizations.of(context).topBarCancel,
            onTap: onCancel,
          ),
          title: Semantics(
            header: true,
            child: Text(
              title!,
              textAlign: TextAlign.center,
              style: AppTextStyles.headline.copyWith(color: c.text),
            ),
          ),
          end: action == null
              ? null
              : TopBarTextButton.confirm(label: action, onTap: onAction),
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
