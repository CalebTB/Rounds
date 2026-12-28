import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_icon_choice.dart';
import 'app_icon_heading.dart';
import 'app_icon_mark.dart';
import 'app_icon_providers.dart';
import 'app_icon_row.dart';

/// The picker once it knows the person has Rounds+ (V2AppIconPick,
/// V2AppIconPicked): the title and its line, the six icons in one group,
/// and under it, `space-3` down, the line naming the group whose Rounds+
/// opens them ([groupName]).
///
/// A tap swaps the phone's icon: the check moves at once (Motion 63) and
/// the iPhone shows its own message. If the phone refuses, the check goes
/// back and a toast says so, with Retry, until another icon is tapped.
class AppIconView extends ConsumerWidget {
  const AppIconView({super.key, required this.groupName});

  final String groupName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final picked =
        ref.watch(appIconPickedProvider).value ?? AppIconChoice.standard;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppIconHeading(),
              AppListGroup(
                children: [
                  for (final choice in AppIconChoice.values)
                    _row(context, ref, choice, picked),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space1,
                  ),
                  child: Text(
                    strings.appIconFoot(groupName),
                    style: AppTextStyles.footnote.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    WidgetRef ref,
    AppIconChoice choice,
    AppIconChoice picked,
  ) {
    final strings = AppLocalizations.of(context);
    return AppIconRow(
      choice: choice,
      detail: choice == AppIconChoice.standard
          ? strings.appIconStandardDetail
          : null,
      mark: choice == picked ? AppIconMarkKind.on : AppIconMarkKind.off,
      onTap: () => unawaited(_pick(context, ref, choice)),
    );
  }

  static Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    AppIconChoice choice,
  ) async {
    // The last pick's toast goes, so its Retry can't undo this one.
    final toasts = ToastHost.maybeOf(context)?..hide();
    final message = AppLocalizations.of(context).appIconFailed;
    // Held here, not asked of the page: Retry may come once it has gone.
    final picker = ref.read(appIconPickedProvider.notifier);
    Future<void> swap() async {
      try {
        await picker.pick(choice);
      } catch (_) {
        toasts?.show(
          AppToastMessage.problem(message, onRetry: () => unawaited(swap())),
        );
      }
    }

    await swap();
  }
}
