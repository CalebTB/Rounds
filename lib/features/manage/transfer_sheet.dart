import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// Transfer ownership (MvpManageTransfer): a sheet, "Transfer ownership"
/// over "Pick who runs The Usuals next. You stay in the group as a
/// member.", a person tile for each of [members], two per row, then the
/// plum button naming the pick, "Make Jordan the owner".
///
/// One can be picked, as one of a radio group: picking another empties
/// the first as it fills (Motion 19 · Tile pick, `AppPersonTile`). Before
/// a pick the button is turned off and says "Pick a member", which no
/// board draws.
///
/// Completes with the member picked, or null for any way out of the sheet.
Future<CrewMember?> pickNewOwner(
  BuildContext context, {
  required String groupName,
  required List<CrewMember> members,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<CrewMember>(
    context: context,
    title: strings.manageTransfer,
    subtitle: strings.manageTransferMessage(groupName),
    builder: (_) => TransferPicker(members: members),
  );
}

/// The sheet's tiles and its button.
class TransferPicker extends StatefulWidget {
  const TransferPicker({super.key, required this.members});

  /// Everyone who can be made owner, in the order the tiles show them.
  final List<CrewMember> members;

  @override
  State<TransferPicker> createState() => _TransferPickerState();
}

class _TransferPickerState extends State<TransferPicker> {
  CrewMember? _picked;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final picked = _picked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        AppTileGrid(
          semanticLabel: strings.crewMembersHeading,
          exclusive: true,
          tiles: [
            for (final member in widget.members)
              AppPersonTile(
                name: member.firstName,
                color: AvatarColor.forJoinOrder(member.joinOrder),
                personId: member.id,
                picked: picked?.id == member.id,
                exclusive: true,
                onTap: () => setState(() => _picked = member),
              ),
          ],
        ),
        AppButton(
          label: picked == null
              ? strings.manageTransferPickFirst
              : strings.manageTransferTo(picked.firstName),
          onPressed: picked == null
              ? null
              : () => Navigator.of(context).pop(picked),
        ),
      ],
    );
  }
}
