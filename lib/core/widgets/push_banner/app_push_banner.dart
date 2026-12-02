import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../brand/circles_mark.dart';
import '../brand/mark_colors.dart';
import '../layout/one_word_fits.dart';
import '../layout/scrolls_when_taller.dart';
import '../layout/text_and_end.dart';
import '../motion/pressable.dart';

/// What the in-app banner says, and where tapping it goes.
@immutable
class AppBannerMessage {
  const AppBannerMessage({this.title, this.body, required this.onOpen});

  /// The push's title, in `callout-strong`.
  final String? title;

  /// The push's line under it, in `footnote` and `text-muted`.
  final String? body;

  /// Opens what the push is about.
  final VoidCallback onOpen;

  /// Whether there is anything to show.
  bool get hasWords => (title ?? '').isNotEmpty || (body ?? '').isNotEmpty;
}

/// How the in-app push banner looks (Motion 9 · Tabs + the bell): a
/// `surface` card with `radius-md` (the token for banners and toasts in
/// `tokens.json`) and `shadow-float`, the mark on a `plum`
/// circle at `avatar-md`, the push's title and line, and "now" at the end.
/// The whole banner opens what the push is about.
///
/// The board leads with the friend's avatar. A push carries no friend's
/// face, only its words, so the banner leads with Rounds' mark, as the
/// phone's own banner leads with the app's icon.
///
/// At large text, "now" goes under the words and the mark over them
/// (`TextAndEnd`), a word wider than the whole line shrinks its words to
/// fit rather than break (`OneWordFits`), and words taller than the room
/// scroll inside it.
///
/// It brings its own transparent `Material`, and with it the theme's
/// default text style: its host sits above every route, in the app's
/// builder, where the only text style is Flutter's debug one, the double
/// yellow underline (Sprint 9's phone finding 1).
class AppPushBanner extends StatelessWidget {
  const AppPushBanner({super.key, required this.message});

  final AppBannerMessage message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final title = message.title ?? '';
    final body = message.body ?? '';
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title.isNotEmpty)
          OneWordFits(
            title,
            style: AppTextStyles.calloutStrong.copyWith(color: c.text),
          ),
        if (body.isNotEmpty)
          OneWordFits(
            body,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    return Material(
      type: MaterialType.transparency,
      child: Pressable(
        onTap: message.onOpen,
        semanticLabel: [title, body].where((s) => s.isNotEmpty).join('. '),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
            boxShadow: context.shadows.shadowFloat,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
              vertical: AppSpacing.space3,
            ),
            child: ExcludeSemantics(
              child: TextAndEnd(
                endLeads: true,
                endMaxShare: null,
                underGap: AppSpacing.space2,
                end: const _Mark(),
                text: TextAndEnd(
                  topAligned: true,
                  underGap: 0,
                  text: ScrollsWhenTaller(child: words),
                  end: Text(
                    strings.inAppBannerNow,
                    style: AppTextStyles.caption.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mark in `on-plum` and coral on a `plum` circle, `avatar-md` wide.
class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarMd),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c.plum, shape: BoxShape.circle),
        child: Center(
          child: CirclesMark(
            colors: MarkColors.onPlum(c),
            size: AppSizes.iconMd,
          ),
        ),
      ),
    );
  }
}
