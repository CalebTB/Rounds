import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// How the search page opens (Motion 76 · Search opens), for the page's
/// field: whether the magnifying glass is growing into it or shrinking
/// back, and where the field has to tell the motion it sits.
///
/// The route puts it over the page. A page with none over it, as in a
/// test of the page alone, just shows its field.
class SearchOpenMotion extends InheritedWidget {
  const SearchOpenMotion({
    super.key,
    required this.animation,
    required this.grows,
    required this.glass,
    required this.field,
    required super.child,
  });

  /// The route's own animation: 0 closed, 1 open.
  final Animation<double> animation;

  /// Whether the glass grows into the field. False with Reduce Motion on,
  /// or when no glass opened the page: the page only crossfades.
  final bool grows;

  /// The glass's circle on the screen, or null when no glass opened the
  /// page.
  final Rect? glass;

  /// Where the field's pill sits on the screen, told by the field once it
  /// is laid out.
  final ValueNotifier<Rect?> field;

  static SearchOpenMotion? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchOpenMotion>();

  /// Whether the travelling pill is drawn now, so the field's own pill
  /// and glass must not be.
  bool get travelling =>
      grows &&
      (animation.status == AnimationStatus.forward ||
          animation.status == AnimationStatus.reverse);

  /// Where the travelling pill is now on the screen, or null when none is
  /// drawn. The field's words ride in it.
  Rect? get pill {
    final glass = this.glass;
    if (!travelling || glass == null) return null;
    return searchPillAt(glass, field.value, animation.value);
  }

  @override
  bool updateShouldNotify(SearchOpenMotion oldWidget) =>
      oldWidget.animation != animation ||
      oldWidget.grows != grows ||
      oldWidget.glass != glass ||
      oldWidget.field != field;
}

/// The travelling pill [at] a point of Motion 76, 0 the [glass] and 1 the
/// [field], on `easeSettle`. Until the field has said where it sits, the
/// pill stays the glass.
Rect searchPillAt(Rect glass, Rect? field, double at) =>
    Rect.lerp(glass, field ?? glass, AppEasing.easeSettle.transform(at))!;

/// The page's own opacity while search opens and closes (Motion 76): it
/// fades in over the first `durationFast` of `durationBase` on the way
/// in, and out over the first `durationFast` of the way back, so the
/// field shrinks to the glass over the screen underneath.
class SearchPageFade extends Animation<double>
    with AnimationWithParentMixin<double> {
  SearchPageFade(this.parent);

  @override
  final Animation<double> parent;

  /// The share of the whole motion the fade takes.
  static final double _share =
      AppDurations.durationFast.inMicroseconds /
      AppDurations.durationBase.inMicroseconds;

  @override
  double get value {
    final at = parent.value;
    final faded = parent.status == AnimationStatus.reverse
        ? (at - (1 - _share)) / _share
        : at / _share;
    return faded.clamp(0, 1);
  }
}

/// The magnifying glass growing into the search field, icon and all, and
/// shrinking back (Motion 76): a `fill` pill that goes from where the
/// [glass] is to where the field is on `easeSettle`, with the icon moving
/// from the glass's middle to the field's start and turning from `text`
/// to `text-muted`. It is drawn only while the route moves, under the
/// page's own words, so the field's hint and what is typed ride in it;
/// the field draws its own pill once it rests.
class GlassToField extends StatelessWidget {
  const GlassToField({
    super.key,
    required this.animation,
    required this.glass,
    required this.field,
  });

  final Animation<double> animation;

  /// The glass's circle on the screen.
  final Rect glass;

  /// The field's pill on the screen, once known.
  final ValueListenable<Rect?> field;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final toStart = Directionality.of(context) == TextDirection.ltr;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([animation, field]),
        builder: (context, _) {
          final status = animation.status;
          if (status != AnimationStatus.forward &&
              status != AnimationStatus.reverse) {
            return const SizedBox.shrink();
          }
          final t = AppEasing.easeSettle.transform(animation.value);
          final to = field.value ?? glass;
          final pill = searchPillAt(glass, field.value, animation.value);
          const half = AppSizes.iconSm / 2;
          final fieldIcon = Offset(
            toStart
                ? to.left + AppSpacing.space3 + half
                : to.right - AppSpacing.space3 - half,
            to.center.dy,
          );
          final icon = Offset.lerp(glass.center, fieldIcon, t)!;
          return Stack(
            children: [
              Positioned.fromRect(
                rect: pill,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.fill,
                    borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                  ),
                ),
              ),
              Positioned(
                left: icon.dx - half,
                top: icon.dy - half,
                child: AppIcon(
                  AppIcons.search,
                  size: AppSizes.iconSm,
                  color: Color.lerp(c.text, c.textMuted, t),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
