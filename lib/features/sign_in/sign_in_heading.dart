import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'note_address.dart';

/// The heading of a sign-in step (MvpEmail, MvpCode): the `title-1`, then
/// the `body` line in `text-muted`, `space-2` apart, with `space-6` before
/// what comes next.
///
/// When the line names the [email], the address is in `body-strong` and
/// `text`, as MvpCode draws it. It goes onto the next line whole when it
/// fits on one, measured at the line's real width and text size, and
/// breaks after its "@" and each "." only when it is wider than the line
/// (`NoteAddress`). A word still wider than the line shrinks the words to
/// fit.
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
          LayoutBuilder(
            builder: (context, box) => WidestWordFits(
              child: Text.rich(_note(context, c, style, box), style: style),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _note(
    BuildContext context,
    AppColors c,
    TextStyle style,
    BoxConstraints box,
  ) {
    final address = email;
    if (address == null) return TextSpan(text: note);
    return NoteAddress(
      note: note,
      address: address,
      addressStyle: AppTextStyles.bodyStrong.copyWith(color: c.text),
    ).span(
      room: box.maxWidth,
      // As the paragraph draws it: what it inherits, under its own style.
      style: DefaultTextStyle.of(context).style.merge(style),
      scaler: MediaQuery.textScalerOf(context),
      direction: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
    );
  }
}
