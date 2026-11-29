import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The heading of a sign-in step (MvpEmail, MvpCode): the `title-1`, then
/// the `body` line in `text-muted`, `space-2` apart, with `space-6` before
/// what comes next.
///
/// When the line names the [email], the address is in `body-strong` and
/// `text`, as MvpCode draws it, and may wrap after its "@" and each ".",
/// so a long address goes onto the next line rather than break anywhere.
/// A word still wider than the line shrinks the words to fit.
class SignInHeading extends StatelessWidget {
  const SignInHeading({
    super.key,
    required this.title,
    required this.note,
    this.email,
  });

  final String title;
  final String note;
  final String? email;

  /// [email] with a place it may wrap after its "@" and each ".": a zero
  /// width space, which is never seen or read.
  static String wrappable(String email) =>
      email.replaceAllMapped(_wrapsAfter, (match) => '${match[0]}​');

  static final _wrapsAfter = RegExp('[@.]');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = AppTextStyles.body.copyWith(color: c.textMuted);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Semantics(
            header: true,
            child: OneWordFits(
              title,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
          WidestWordFits(child: Text.rich(_note(c), style: style)),
        ],
      ),
    );
  }

  TextSpan _note(AppColors c) {
    final address = email;
    final at = address == null ? -1 : note.indexOf(address);
    if (address == null || at < 0) return TextSpan(text: note);
    return TextSpan(
      children: [
        TextSpan(text: note.substring(0, at)),
        TextSpan(
          text: wrappable(address),
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        TextSpan(text: note.substring(at + address.length)),
      ],
    );
  }
}
