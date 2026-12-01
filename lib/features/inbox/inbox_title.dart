import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// "Notifications" in `title-1` under the top bar, `space-2` above and
/// below and `space-1` in from the sides (MvpInbox, MvpInboxEmpty). At the
/// largest text on a small phone the one word shrinks to fit rather than
/// break (`OneWordFits`).
class InboxTitle extends StatelessWidget {
  const InboxTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space1,
        vertical: AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: OneWordFits(
          AppLocalizations.of(context).inboxTitle,
          style: AppTextStyles.title1.copyWith(color: context.colors.text),
        ),
      ),
    );
  }
}
