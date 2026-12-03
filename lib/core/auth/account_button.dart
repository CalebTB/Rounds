import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/crew/crew_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../pushes/device_registration.dart';
import '../setup/setup_gate.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';
import 'auth_providers.dart';
import 'stand_in/test_people.dart';

/// Your avatar in a tab's top bar, opening the "Sign out?" sheet (built
/// like MvpSettingsSignOut). Features place it; this file decides what it
/// does.
///
/// In development and profile builds only, for anyone signed in, test
/// person or real account (Sprint 4, decision 18). A release build shows
/// nothing, since sign-out is Sprint 11's: `kReleaseMode` is a constant, so
/// everything after its check, the test people's list included, is left
/// out of that build.
///
/// Its colour is yours for good: your place in your group's join order
/// (Avatar README), as on the Crew tab, with your first name's initial.
/// While the group's first read is out it waits unseen in its place for
/// the quiet wait (`QuietStart`), so a quick read never shows a colour that
/// then changes. After that, and if the group can't be read, a test person
/// shows their place among the test people, so Sign out is always in reach.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kReleaseMode) return const SizedBox.shrink();
    final id = ref.watch(signedInPersonProvider).value?.id;
    if (id == null) return const SizedBox.shrink();
    final listed = testPeople.indexWhere((p) => p.id == id);
    final groupId = ref.watch(currentGroupIdProvider);
    final group = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId));
    final waiting = group != null && !group.hasValue && !group.hasError;
    final member = group?.value?.member(id);
    final name =
        member?.firstName ?? (listed < 0 ? '' : testPeople[listed].firstName);
    final order = member?.joinOrder ?? (listed < 0 ? 0 : listed);
    final avatar = Semantics(
      hint: AppLocalizations.of(context).accountButtonHint,
      child: AppAvatar(
        name: name,
        color: AvatarColor.forJoinOrder(order),
        personId: id,
        size: AvatarSize.topBar,
        onTap: () => _openSheet(context, ref),
      ),
    );
    return waiting ? QuietStart(child: avatar) : avatar;
  }

  Future<void> _openSheet(BuildContext context, WidgetRef ref) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.of(context);
    final signOut = await showAppSheet<bool>(
      context: context,
      title: strings.accountSheetTitle,
      builder: (sheet) => _SignOutBody(strings: strings),
    );
    if (signOut == true) await _signOut(ref, toasts, strings);
  }

  /// Signs out, first taking this phone's push token off the person, so
  /// the next one on this phone gets none of their pushes; that never holds
  /// up signing out (`DeviceRegistration.forget`). If signing out fails, a
  /// problem toast says so, and its Retry tries again the same way, as
  /// often as it takes.
  static Future<void> _signOut(
    WidgetRef ref,
    ToastController toasts,
    AppLocalizations strings,
  ) async {
    final auth = ref.read(authServiceProvider);
    await ref.read(deviceRegistrationProvider).forget();
    try {
      await auth.signOut();
    } catch (_) {
      toasts.show(
        AppToastMessage.problem(
          strings.accountSignOutFailed,
          onRetry: () => _signOut(ref, toasts, strings),
        ),
      );
    }
  }
}

/// The sheet's line and its two buttons: Sign out, then Cancel.
class _SignOutBody extends StatelessWidget {
  const _SignOutBody({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Text(
          strings.accountSheetNote,
          style: AppTextStyles.callout.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: strings.accountSignOut,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.accountCancel,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => navigator.pop(false),
            ),
          ],
        ),
      ],
    );
  }
}
