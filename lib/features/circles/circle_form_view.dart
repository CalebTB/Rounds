import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/crew_roster.dart';
import 'circle_form.dart';
import 'circle_overline.dart';

/// New circle's and Edit circle's fields (V2CircleNew): the Circle name
/// field, "Who's in · 3 picked" over the group's other members as white
/// person cards, two per row, to pick, and the line that says you're in it too
/// and the rest of the group isn't told. Edit ends with the Delete circle
/// row ([onDelete]), which no board draws.
///
/// The screen's `PinnedActionBody` scrolls it.
class CircleFormView extends StatelessWidget {
  const CircleFormView({
    super.key,
    required this.form,
    required this.group,
    required this.personId,
    required this.nameController,
    this.nameMaxLength,
    this.onDelete,
  });

  final CircleForm form;
  final CrewGroup group;
  final String? personId;
  final TextEditingController nameController;

  /// The longest name the server takes (`circle_name_max_length`), so the
  /// field stops there and counts down. Null until the limit has loaded.
  final int? nameMaxLength;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final others = [
      for (final member in crewRoster(group, personId))
        if (member.id != personId) member,
    ];
    final delete = onDelete;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: AppTextField(
            label: strings.circleFormName,
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofocus: form.isNew,
            maxLength: nameMaxLength,
            onChanged: (value) => form.name = value,
          ),
        ),
        ListenableBuilder(
          listenable: form,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CircleOverline(
                strings.circleFormWho(form.picked.length),
                top: AppSpacing.space5,
              ),
              AppTileGrid(
                semanticLabel: strings.circleFormWhoLabel,
                tiles: [
                  for (final member in others)
                    AppPersonTile(
                      name: member.firstName,
                      color: AvatarColor.forPerson(member.id),
                      personId: member.id,
                      picked: form.isPicked(member.id),
                      onTap: () => form.toggle(member.id),
                      card: true,
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            0,
          ),
          child: Text(
            strings.circleFormNote(group.name),
            style: AppTextStyles.footnote.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
        if (delete != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space6),
            child: AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  destructive: true,
                  title: strings.circleFormDelete,
                  onTap: delete,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
