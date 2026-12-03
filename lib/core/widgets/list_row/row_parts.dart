import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/pressable.dart';

/// The leading icon of a destination row: an `icon-sm` icon on a `bg`
/// tile with `radius-xs`, as wide as a row avatar (ListRow README), in
/// `text`, or in [color] when the row's words are another colour, as
/// Settings' Delete account is `danger` (MvpSettings).
class AppRowIcon extends StatelessWidget {
  const AppRowIcon(this.icon, {super.key, this.color});

  final AppIcons icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: BorderRadius.circular(AppRadii.radiusXs),
        ),
        child: Center(
          child: AppIcon(icon, size: AppSizes.iconSm, color: color ?? c.text),
        ),
      ),
    );
  }
}

/// A row's trailing value in `text-muted` ("On").
class AppRowValue extends StatelessWidget {
  const AppRowValue(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.body.copyWith(color: context.colors.textMuted),
    );
  }
}

/// The chevron at the end of a row that goes somewhere, in `text-subtle`.
class AppRowChevron extends StatelessWidget {
  const AppRowChevron({super.key});

  @override
  Widget build(BuildContext context) {
    return AppIcon(
      AppIcons.chevronForward,
      size: AppSizes.iconSm,
      color: context.colors.textSubtle,
    );
  }
}

/// Takes a row's value away, in the chevron's place at the row's end
/// (`AppListRow.inPlaceOfChevron`): an × as big as the chevron and in its
/// `text-subtle`, as iPhone ends a field with its clear button.
///
/// It is laid out in the chevron's own `icon-sm` box, so the row's value
/// ends where the value of a row with a chevron does. Its tap area is
/// still `tap-min` each way, reaching out from the × towards the row's
/// words and above and below it; the row's side padding, past the ×, is
/// the row's own.
///
/// For a value that may be left empty once set, such as an event's time
/// (Sprint 2, decision 10). [semanticLabel] says what it clears ("Clear
/// the time").
///
/// A null [onTap] is the × that can't be tapped now, as while something
/// saving would conflict: it stays, so the row keeps its shape, at half
/// opacity (`ComponentAmounts.subtleDisabledOpacity`), and screen readers
/// hear it as disabled.
class AppRowClear extends StatelessWidget {
  const AppRowClear({
    super.key,
    required this.semanticLabel,
    required this.onTap,
  });

  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return _ReachingTap(
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        child: Opacity(
          opacity: onTap == null ? ComponentAmounts.subtleDisabledOpacity : 1,
          child: AppIcon(
            AppIcons.close,
            size: AppSizes.iconSm,
            color: context.colors.textSubtle,
          ),
        ),
      ),
    );
  }
}

/// Takes a touch anywhere `tap-min` wide from its end edge and `tap-min`
/// tall around its middle, and hands it to [child] as a touch inside it.
class _ReachingTap extends SingleChildRenderObjectWidget {
  const _ReachingTap({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReachingTap(Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderReachingTap).textDirection = Directionality.of(
      context,
    );
  }
}

class _RenderReachingTap extends RenderProxyBox {
  _RenderReachingTap(this._textDirection);

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
  }

  Rect get _area {
    final reach = math.max(AppSizes.tapMin, size.width);
    final tall = math.max(AppSizes.tapMin, size.height);
    final top = (size.height - tall) / 2;
    return _textDirection == TextDirection.rtl
        ? Rect.fromLTWH(0, top, reach, tall)
        : Rect.fromLTWH(size.width - reach, top, reach, tall);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!_area.contains(position)) return false;
    final inside = Offset(
      position.dx.clamp(0, size.width),
      position.dy.clamp(0, size.height),
    );
    child?.hitTest(result, position: inside);
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
