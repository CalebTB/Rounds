import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../layout/widest_word_fits.dart';
import '../button/app_icon_button.dart';
import '../icons/app_icons.dart';

/// The panel of a sheet (Sheet README): `surface`, top corners
/// `radius-xl`, `shadow-float`, the grabber, a header with the title, an
/// optional `footnote` line and the close button, then the content with
/// `space-6` side margins and `space-4` between the parts, as every screen
/// board that draws a sheet does. It is padded at the bottom by `space-6` plus the
/// home indicator inset.
class AppSheetPanel extends StatelessWidget {
  const AppSheetPanel({
    super.key,
    required this.title,
    required this.onClose,
    required this.child,
    this.subtitle,
    this.onDragUpdate,
    this.onDragEnd,
    this.onBg = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final Widget child;

  /// How far a finger moved the panel down, and the panel's height.
  final void Function(double delta, double panelHeight)? onDragUpdate;

  /// The downward speed of the finger as it let go, in points a second.
  final ValueChanged<double>? onDragEnd;

  /// Draws the panel on `bg` instead of `surface`, for a sheet whose
  /// boards set its fields and groups on `surface` boxes that must stand
  /// out from it (V2PollAsk, V2HeadcountAsk).
  final bool onBg;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final note = subtitle;
    final homeInset = MediaQuery.paddingOf(context).bottom;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (details) =>
            onDragUpdate?.call(details.primaryDelta!, context.size!.height),
        onVerticalDragEnd: (details) =>
            onDragEnd?.call(details.velocity.pixelsPerSecond.dy),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: onBg ? c.bg : c.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.radiusXl),
            ),
            boxShadow: context.shadows.shadowFloat,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.space2,
                bottom: AppSpacing.space6 + homeInset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Grabber(),
                  // The header scrolls with the content once the two are
                  // taller than the sheet may be, as a long title is at
                  // the largest text on a small phone.
                  Flexible(
                    child: SingleChildScrollView(
                      // Clamping, so a sheet whose content fits can be
                      // dragged down from anywhere.
                      physics: const ClampingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            // As every screen board that draws a sheet does:
                            // `space-6` at the sides, `space-4` between grabber,
                            // header and body.
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.space6,
                              AppSpacing.space4,
                              AppSpacing.space6,
                              AppSpacing.space4,
                            ),
                            child: Row(
                              spacing: AppSpacing.space3,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Semantics(
                                        header: true,
                                        // A word wider than the room
                                        // beside the close button, as
                                        // "ownership" is at the largest
                                        // text on a small phone, shrinks
                                        // the title rather than break.
                                        child: WidestWordFits(
                                          child: Text(
                                            title,
                                            style: AppTextStyles.headline
                                                .copyWith(color: c.text),
                                          ),
                                        ),
                                      ),
                                      if (note != null)
                                        Text(
                                          note,
                                          style: AppTextStyles.footnote
                                              .copyWith(color: c.textMuted),
                                        ),
                                    ],
                                  ),
                                ),
                                AppIconButton(
                                  icon: AppIcons.close,
                                  semanticLabel: AppLocalizations.of(
                                    context,
                                  ).sheetClose,
                                  onPressed: onClose,
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.space6,
                            ),
                            child: child,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The pill at the top of a sheet that says it can be dragged. The tokens
/// have no grabber size; `icon-button` (36) and `space-1` stand in for the
/// board's 36 by 5.
class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: AppSizes.iconButton,
        height: AppSpacing.space1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.fill,
            borderRadius: BorderRadius.circular(AppRadii.radiusPill),
          ),
        ),
      ),
    );
  }
}
