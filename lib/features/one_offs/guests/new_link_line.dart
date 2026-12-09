import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The link card's last line (V2OneOffHostGuests): "Anyone with the link
/// can answer. Tap a guest to remove them, or make a new link." in
/// `footnote` and `text-muted`, "make a new link" underlined in `text`.
/// The whole line is the target, at least `tap-min` tall, and makes a new
/// link through [onNewLink]; null while it can't.
class NewLinkLine extends StatelessWidget {
  const NewLinkLine({super.key, required this.onNewLink});

  final VoidCallback? onNewLink;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final link = strings.guestLinkNewLink;
    final line = strings.guestLinkHint(link);
    final at = line.indexOf(link);
    final style = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final words = at < 0
        ? TextSpan(text: line)
        : TextSpan(
            children: [
              TextSpan(text: line.substring(0, at)),
              TextSpan(
                text: link,
                style: style.copyWith(
                  color: onNewLink == null ? c.textMuted : c.text,
                  decoration: TextDecoration.underline,
                  decorationColor: onNewLink == null ? c.textMuted : c.text,
                ),
              ),
              TextSpan(text: line.substring(at + link.length)),
            ],
          );
    return Semantics(
      button: onNewLink != null,
      enabled: onNewLink != null,
      label: line,
      excludeSemantics: true,
      onTap: onNewLink,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onNewLink,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text.rich(words, style: style),
          ),
        ),
      ),
    );
  }
}
