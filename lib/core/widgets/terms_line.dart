import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// "By continuing you agree to the Terms and Privacy Policy.", in
/// `caption`, centred, under a sheet's or a screen's buttons (MvpInviteSheet,
/// MvpWelcome). [line] is the whole sentence, with [link] in it, which is
/// drawn underlined in [linkColor]; the rest is in [color].
///
/// The whole line is the target, at least `tap-min` tall, and [onOpen]
/// opens the page.
class TermsLine extends StatelessWidget {
  const TermsLine({
    super.key,
    required this.line,
    required this.link,
    required this.color,
    required this.linkColor,
    required this.onOpen,
  });

  final String line;
  final String link;
  final Color color;
  final Color linkColor;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final at = line.indexOf(link);
    final style = AppTextStyles.caption.copyWith(color: color);
    final words = at < 0
        ? TextSpan(text: line)
        : TextSpan(
            children: [
              TextSpan(text: line.substring(0, at)),
              TextSpan(
                text: link,
                style: style.copyWith(
                  color: linkColor,
                  decoration: TextDecoration.underline,
                  decorationColor: linkColor,
                ),
              ),
              TextSpan(text: line.substring(at + link.length)),
            ],
          );
    return Semantics(
      link: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Center(
            child: Text.rich(words, textAlign: TextAlign.center, style: style),
          ),
        ),
      ),
    );
  }
}
