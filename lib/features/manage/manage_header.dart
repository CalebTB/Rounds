import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../crew/crew_group.dart';
import '../crew/group_mark.dart';
import 'manage_camera_badge.dart';

/// The top of Group settings (MvpManage, MvpManagePhoto, MvpManageMember):
/// the group's mark, its photo or the letter tile (`GroupMark`), then
/// `space-4` after it the name in `title-1` over [line] in `callout` and
/// `text-muted` ("You own this group · 8 members"). `space-3` above,
/// `space-4` below, `space-1` in from the sides.
///
/// With [onPhoto], the owner's, the mark is a button that opens the photo's
/// action sheet, heard as [photoLabel], and wears the camera badge
/// (`ManageCameraBadge`) at its bottom corner. The name wraps rather than cut
/// off; once its widest word wouldn't fit beside the mark, at the largest
/// text on a small phone, the mark goes over the words (`TextAndEnd`), as
/// on the group card; a word wider than the whole width shrinks the name
/// to fit rather than break (`WidestWordFits`).
class ManageHeader extends StatelessWidget {
  const ManageHeader({
    super.key,
    required this.group,
    required this.line,
    this.onPhoto,
    this.photoLabel,
  });

  final CrewGroup group;
  final String line;
  final VoidCallback? onPhoto;
  final String? photoLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final mark = GroupMark(
      name: group.name,
      photoPath: group.photoPath,
      groupId: group.id,
    );
    final tap = onPhoto;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space3,
        AppSpacing.space1,
        AppSpacing.space4,
      ),
      child: TextAndEnd(
        endLeads: true,
        endMaxShare: null,
        beside: AppSpacing.space4,
        underGap: AppSpacing.space4,
        end: tap == null
            ? mark
            : Pressable(
                onTap: tap,
                semanticLabel: photoLabel,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    mark,
                    // `space-1` past the mark's bottom and end corner.
                    const PositionedDirectional(
                      end: -AppSpacing.space1,
                      bottom: -AppSpacing.space1,
                      child: ManageCameraBadge(),
                    ),
                  ],
                ),
              ),
        text: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: WidestWordFits(
                child: Text(
                  group.name,
                  style: AppTextStyles.title1.copyWith(color: c.text),
                ),
              ),
            ),
            Text(
              line,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
