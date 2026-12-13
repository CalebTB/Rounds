import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';

/// The top of a member's profile (MvpMember): their `avatar-lg` circle in
/// their colour, `space-4` before their first name in `title-1`, and under
/// it, in `callout` and `text-muted`, "Owner of The Usuals" for the
/// group's owner or "In The Usuals" for anyone else (MvpMemberMenu).
///
/// Once the name's widest word wouldn't fit beside the circle, as at the
/// largest text on a small phone, the circle goes above the words, as
/// iPhone lays out its own rows then (`TextAndEnd`); a one-word name still
/// wider than the screen shrinks to fit rather than break (`OneWordFits`).
class MemberHeader extends StatelessWidget {
  const MemberHeader({
    super.key,
    required this.member,
    required this.groupName,
    this.avatar,
    this.line,
  });

  final CrewMember member;

  /// The group they are shown in, or null with none (Sprint 17: someone
  /// whose only places are one-offs), when [line] says nothing either.
  final String? groupName;

  /// In place of the circle, as Your profile's with your photo
  /// (`YouAvatar`); the same `avatar-lg` size.
  final Widget? avatar;

  /// In place of "In The Usuals" under the name, as Your profile's "In 3
  /// groups" (V2You, Sprint 16).
  final String? line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space4,
      underGap: AppSpacing.space3,
      end:
          avatar ??
          AppAvatar(
            name: member.firstName,
            color: AvatarColor.forPerson(member.id),
            personId: member.id,
            size: AvatarSize.lg,
          ),
      text: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: OneWordFits(
              member.firstName,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
          if (_line(strings) case final words?)
            Text(
              words,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
        ],
      ),
    );
  }

  String? _line(AppLocalizations strings) {
    final group = groupName;
    if (line != null || group == null) return line;
    return member.isOwner
        ? strings.memberOwnerOf(group)
        : strings.memberIn(group);
  }
}
