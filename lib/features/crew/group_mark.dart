import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/group_tint.dart';
import 'crew_providers.dart';

/// The group's mark: its photo, centre-cropped into the `avatar-lg`
/// rounded square in `radius-lg` (MvpManagePhoto), or the letter tile
/// while there is none, while the photo's link loads, and when it can't
/// load. Wherever the letter tile shows, this goes in its place
/// (`GroupCard.mark`), so a photo set on one phone shows on every other
/// once their group is read again.
class GroupMark extends ConsumerWidget {
  const GroupMark({
    super.key,
    required this.name,
    required this.photoPath,
    this.groupId,
  });

  final String name;
  final String? photoPath;

  /// Whose tint the letter tile takes (`groupTintOf`): one of the person's
  /// groups, or null for lavender, as on an invite to a group not joined.
  final String? groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = photoPath;
    final letter = GroupLetterTile(name: name, tint: groupTintOf(ref, groupId));
    if (path == null) return letter;
    final link = ref.watch(groupPhotoLinkProvider(path)).value;
    if (link == null) return letter;
    return Semantics(
      image: true,
      label: AppLocalizations.of(context).managePhotoLabel(name),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.radiusLg),
        child: SizedBox.fromSize(
          size: const Size.square(AppSizes.avatarLg),
          child: Image.network(
            link.toString(),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            frameBuilder: (context, child, frame, synchronous) =>
                frame == null && !synchronous ? letter : child,
            errorBuilder: (context, error, stack) => letter,
          ),
        ),
      ),
    );
  }
}
