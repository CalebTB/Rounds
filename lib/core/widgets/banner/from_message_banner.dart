import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// The banner over a form filled in from a chat message (Chat piece 4:
/// V2BringFromChat, V2ExpenseFromChat, V2CreateFromChat, V2PollFromChat):
/// on `mint-tint` with `radius-md`, the quote mark, then "From your
/// message" (or "From Dana's message") in `footnote` over the message's
/// words in `callout-strong`, all in `mint-ink`.
///
/// It sits at the top of the form; the form gives it its margin. The
/// message's words show whole, wrapping as they need.
class FromMessageBanner extends StatelessWidget {
  const FromMessageBanner({super.key, required this.text, this.authorName});

  /// The message's words, as sent.
  final String text;

  /// Who sent it, or null when it is your own.
  final String? authorName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final from = switch (authorName) {
      final name? => words.fromTheirMessage(name),
      null => words.fromYourMessage,
    };
    return Semantics(
      container: true,
      label: '$from: $text',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.mintTint,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusMd),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space3,
            children: [
              AppIcon(
                AppIcons.quote,
                color: c.mintInk,
                size: ComponentAmounts.fromMessageIcon,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      from,
                      style: AppTextStyles.footnote.copyWith(color: c.mintInk),
                    ),
                    Text(
                      text,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.mintInk,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
