import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../groups/group_summary.dart';
import '../../groups/my_groups.dart';
import 'open_rounds_plus.dart';
import 'photos_locked_examples.dart';
import 'rounds_plus_chip.dart';

/// What a past event's Photos page shows in a group that has never had
/// Rounds+ (V2PhotosLocked): one card with three sample pictures under a
/// padlock, what the pass would do here with the Rounds+ chip at the end
/// of its first line, and See Rounds+.
///
/// The event's Photos page (photos-1 Part B) places it under the switch,
/// `space-1` below the switch's own `space-3`. It is the card alone: it
/// takes the width it is given, is as tall as its content, and doesn't
/// scroll, so it goes inside the page's own scroll view.
class PhotosLockedPage extends ConsumerWidget {
  const PhotosLockedPage({super.key, required this.groupId});

  /// Whose Rounds+ it offers.
  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    // How many one pass would cover. Until the groups are read, and for a
    // group that isn't the person's, the sentence that counts is left out.
    final people = ref.watch(
      myGroupsProvider.select((groups) {
        for (final group in groups.value ?? const <GroupSummary>[]) {
          if (group.groupId == groupId) return group.memberCount;
        }
        return 0;
      }),
    );
    return AppCard(
      kind: AppCardKind.section,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          const PhotosLockedExamples(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.space1,
            children: [
              Row(
                spacing: AppSpacing.space3,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        strings.photosLockedTitle,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                    ),
                  ),
                  const RoundsPlusChip(),
                ],
              ),
              Text(
                strings.photosLockedBody(people),
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
          AppButton(
            label: strings.photosLockedSeePlus,
            size: AppButtonSize.medium,
            onPressed: () => openRoundsPlus(context, ref, groupId),
          ),
        ],
      ),
    );
  }
}
