import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'one_off_top_bar.dart';

/// A one-off's Money tab (V2OneOffMoney, Sprint 17): the top bar and its
/// title, while the tab itself is still to come.
class OneOffMoneyTab extends StatelessWidget {
  const OneOffMoneyTab({super.key});

  // TODO(sprint-17): build V2OneOffMoney here: the one-off's costs and
  // who owes whom, from `event_people`'s pay links.
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppScreen(
      topBar: const OneOffTopBar(),
      body: ContentMargins(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space1,
            ),
            child: Semantics(
              header: true,
              child: Text(
                AppLocalizations.of(context).oneOffMoneyTitle,
                style: AppTextStyles.title1.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
