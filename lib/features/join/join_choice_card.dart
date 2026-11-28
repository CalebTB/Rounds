import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One of the two ways in on Join or start a group (MvpGroup): a section
/// card with its `headline` heading, the `footnote` line right under it in
/// `text-muted`, then its field `space-3` below.
class JoinChoiceCard extends StatelessWidget {
  const JoinChoiceCard({
    super.key,
    required this.title,
    required this.note,
    required this.field,
  });

  final String title;
  final String note;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTextStyles.headline.copyWith(color: c.text),
                ),
              ),
              Text(
                note,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
          field,
        ],
      ),
    );
  }
}
