import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/crew/crew_providers.dart';
import '../../features/you/you_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../navigation/app_routes.dart';
import '../navigation/tab_of_page.dart';
import '../setup/setup_gate.dart';
import '../widgets/widgets.dart';
import 'auth_providers.dart';

/// Your avatar in a tab's top bar, opening Your profile inside that tab
/// (`AppRoutes.youOn`; Sprint 11, decision 7). Features place it; this file
/// decides what it does. In every build, for anyone signed in.
///
/// Its colour is yours for good: your place in your group's join order
/// (Avatar README), as on the Crew tab, with your first name's initial.
/// While the group's first read is out it waits unseen in its place for
/// the quiet wait (`QuietStart`), so a quick read never shows a colour that
/// then changes. If the group can't be read it shows the first colour with
/// no initial, still opening Your profile. With no group, only one-offs
/// (Sprint 17), the initial comes from your own profile.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(signedInPersonProvider).value?.id;
    if (id == null) return const SizedBox.shrink();
    final groupId = ref.watch(currentGroupIdProvider);
    final group = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId));
    final waiting = group != null && !group.hasValue && !group.hasError;
    final member = group?.value?.member(id);
    final avatar = Semantics(
      hint: AppLocalizations.of(context).accountButtonHint,
      child: AppAvatar(
        name:
            member?.firstName ??
            (groupId == null
                ? ref.watch(youProfileProvider).value?.firstName ?? ''
                : ''),
        color: AvatarColor.forPerson(id),
        personId: id,
        size: AvatarSize.topBar,
        onTap: () => context.go(AppRoutes.youOn(tabOfPage(context).path)),
      ),
    );
    return waiting ? QuietStart(child: avatar) : avatar;
  }
}
