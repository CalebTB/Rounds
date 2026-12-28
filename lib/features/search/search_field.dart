import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'search_open_motion.dart';

/// Whether the search page stacks for large text (V2SearchLarge): Cancel
/// over the field, and found events without their date tiles.
bool searchIsStacked(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) >=
    SearchAmounts.stackedFromTextScale;

/// The search page's top: the field and Cancel beside it (V2SearchEmpty),
/// or Cancel over the field at large text (V2SearchLarge).
class SearchHeader extends StatelessWidget {
  const SearchHeader({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    required this.onCancel,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// "Search The Usuals".
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final field = SearchField(
      controller: controller,
      focusNode: focusNode,
      hint: hint,
      onChanged: onChanged,
    );
    final cancel = Pressable(
      onTap: onCancel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            strings.searchCancel,
            style: AppTextStyles.callout.copyWith(color: context.colors.text),
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.topBar),
        child: searchIsStacked(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space3,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: cancel,
                  ),
                  field,
                ],
              )
            : Row(
                spacing: AppSpacing.space3,
                children: [
                  Expanded(child: field),
                  cancel,
                ],
              ),
      ),
    );
  }
}

/// The search field: a `fill` pill with the magnifying glass, what is
/// typed in `body`, and a round Clear once there is something to clear
/// (V2SearchEmpty, V2SearchTyping).
///
/// While the page opens or closes (Motion 76) the pill and the glass are
/// the route's to draw, growing from the Events tab's glass, with the
/// field's words riding in the pill; the field tells the route where it
/// sits and draws its own again once it rests.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_typed);
  }

  @override
  void didUpdateWidget(SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_typed);
      widget.controller.addListener(_typed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_typed);
    super.dispose();
  }

  void _typed() => setState(() {});

  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
    widget.focusNode.requestFocus();
  }

  /// Tells the opening motion where the pill sits, once it is laid out.
  void _tell(SearchOpenMotion motion) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Only while the page isn't moving aside for one pushed over it.
      final route = ModalRoute.of(context);
      if (route != null && !route.secondaryAnimation!.isDismissed) return;
      final box = context.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        motion.field.value = box.localToGlobal(Offset.zero) & box.size;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = SearchOpenMotion.maybeOf(context);
    if (motion == null) return _pill(c, drawn: true);
    if (motion.grows) _tell(motion);
    final toStart = Directionality.of(context) == TextDirection.ltr;
    return AnimatedBuilder(
      animation: Listenable.merge([motion.animation, motion.field]),
      builder: (context, _) {
        // While the pill travels, the words ride in it: moved with its
        // leading edge and cut to its shape, at their own size.
        final pill = motion.pill;
        final at = motion.field.value;
        final rides = pill != null && at != null;
        return ClipRRect(
          clipBehavior: rides ? Clip.antiAlias : Clip.none,
          clipper: rides ? _InPill(pill.shift(-at.topLeft)) : null,
          child: Transform.translate(
            offset: rides
                ? Offset(
                    toStart ? pill.left - at.left : pill.right - at.right,
                    0,
                  )
                : Offset.zero,
            child: _pill(c, drawn: !motion.travelling),
          ),
        );
      },
    );
  }

  Widget _pill(AppColors c, {required bool drawn}) {
    final strings = AppLocalizations.of(context);
    final body = AppTextStyles.body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.focusNode.requestFocus,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: drawn ? c.fill : null,
          borderRadius: BorderRadius.circular(AppRadii.radiusPill),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.space3,
              end: AppSpacing.space2,
            ),
            child: Row(
              spacing: AppSpacing.space2,
              children: [
                Visibility(
                  visible: drawn,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: AppIcon(
                    AppIcons.search,
                    size: AppSizes.iconSm,
                    color: c.textMuted,
                  ),
                ),
                Expanded(
                  child: Material(
                    type: MaterialType.transparency,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      autofocus: true,
                      maxLines: 1,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      textCapitalization: TextCapitalization.none,
                      onChanged: widget.onChanged,
                      cursorColor: c.coral,
                      style: body.copyWith(color: c.text),
                      decoration: InputDecoration.collapsed(
                        hintText: widget.hint,
                        hintStyle: body.copyWith(color: c.textSubtle),
                      ),
                    ),
                  ),
                ),
                if (widget.controller.text.isNotEmpty)
                  TapSlop(
                    child: Pressable(
                      onTap: _clear,
                      semanticLabel: strings.searchClear,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(
                            (AppSizes.avatarXs - SearchAmounts.clearIcon) / 2,
                          ),
                          child: AppIcon(
                            AppIcons.clear,
                            size: SearchAmounts.clearIcon,
                            color: c.textMuted,
                          ),
                        ),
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

/// Cuts the field's words to the travelling [pill], given in the field's
/// own coordinates.
class _InPill extends CustomClipper<RRect> {
  const _InPill(this.pill);

  final Rect pill;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(pill, const Radius.circular(AppRadii.radiusPill));

  @override
  bool shouldReclip(_InPill oldClipper) => oldClipper.pill != pill;
}
