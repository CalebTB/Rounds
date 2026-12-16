import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The row across the foot of a live card (V2ChatCardRsvp,
/// V2ChatCardPoll): [faces], when there are any, then [words] in
/// `footnote`, `text-muted`, `space-2` apart, and at its end Open with its
/// chevron in `callout-strong`, at least `tap-min` tall. The words tick as
/// they change (Motion 42, "the count rolls"), and a face drops in
/// (`ChatCardFaces`).
class LiveCardFooter extends StatelessWidget {
  const LiveCardFooter({
    super.key,
    required this.words,
    required this.title,
    required this.onOpen,
    this.faces = const [],
  });

  final String words;

  /// The event's name, for what a screen reader hears for Open.
  final String title;
  final VoidCallback onOpen;
  final List<AvatarPerson> faces;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Row(
      spacing: AppSpacing.space2,
      children: [
        Expanded(
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              if (faces.isNotEmpty)
                ChatCardFaces(people: faces, ring: c.surface),
              Flexible(
                child: TickIn(
                  value: words,
                  child: Text(
                    words,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
              ),
            ],
          ),
        ),
        Pressable(
          onTap: onOpen,
          semanticLabel: strings.chatCardOpenLabel(title),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1 / 2,
                children: [
                  Text(
                    strings.chatCardOpen,
                    style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                  ),
                  AppIcon(
                    AppIcons.chevronForward,
                    size: LiveCardAmounts.openChevron,
                    color: c.text,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
