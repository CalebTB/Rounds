import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../birthday_models.dart';

/// The faces of those who have signed (V2BdayHomeLast): up to
/// `signerFacesShown` `avatar-xs` faces, each over the one before by
/// `signerFaceOverlap` and ringed in `surface`. Only seen: the line beside
/// it says how many signed.
class BirthdaySignerFaces extends StatelessWidget {
  const BirthdaySignerFaces({super.key, required this.signers});

  final List<BirthdayFace> signers;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = signers.take(BirthdayPlanAmounts.signerFacesShown).toList();
    const box = AppSizes.avatarXs;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, face) in shown.indexed)
            Align(
              alignment: AlignmentDirectional.centerStart,
              // The last face shows whole; each before it is overlapped.
              widthFactor: index == shown.length - 1
                  ? 1
                  : (box - BirthdayPlanAmounts.signerFaceOverlap) / box,
              child: AppAvatar(
                name: face.name,
                color: AvatarColor.forPerson(face.id),
                personId: face.id,
                size: AvatarSize.xs,
                ring: c.surface,
              ),
            ),
        ],
      ),
    );
  }
}
