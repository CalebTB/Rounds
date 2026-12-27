import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'app_icon_choice.dart';
import 'app_icon_heading.dart';
import 'app_icon_locked_card.dart';
import 'app_icon_mark.dart';
import 'app_icon_pass.dart';
import 'app_icon_providers.dart';
import 'app_icon_row.dart';

/// The picker once it knows whether the person has Rounds+ (V2AppIconPick,
/// V2AppIconPicked, V2AppIconLocked): the title and its line, the six
/// icons in one group, and under it, `space-3` down, the line naming the
/// group whose Rounds+ opens them, or the Rounds+ card for a person
/// without it.
///
/// With Rounds+, a tap swaps the phone's icon: the check moves at once
/// (Motion 63) and the iPhone shows its own message. If the phone
/// refuses, the check goes back and a toast says so, with Retry. Without
/// it, Standard is the only one to pick and the others lead where See
/// Rounds+ does ([onSeePlus]). An icon picked while the person had
/// Rounds+ keeps its check until the app puts Standard back
/// (`AppIconReturnCheck`).
class AppIconView extends ConsumerWidget {
  const AppIconView({super.key, required this.pass, required this.onSeePlus});

  final AppIconPass pass;

  /// Opens what See Rounds+ leads to; null when there is nothing to open.
  final VoidCallback? onSeePlus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final picked =
        ref.watch(appIconPickedProvider).value ?? AppIconChoice.standard;
    final group = pass.groupName;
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
                child: group == null
                    ? AppIconLockedCard(onSeePlus: onSeePlus)
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space1,
                        ),
                        child: Text(
                          strings.appIconFoot(group),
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
    final on = choice == picked;
    final locked = !on && choice.withPlus && !pass.on;
    return AppIconRow(
      choice: choice,
      detail: choice == AppIconChoice.standard
          ? strings.appIconStandardDetail
          : null,
      mark: on
          ? AppIconMarkKind.on
          : locked
          ? AppIconMarkKind.locked
          : AppIconMarkKind.off,
      onTap: locked ? onSeePlus : () => unawaited(_pick(context, ref, choice)),
    );
  }

  static Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    AppIconChoice choice,
  ) async {
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    final picker = ref.read(appIconPickedProvider.notifier);
    try {
      await picker.pick(choice);
    } catch (_) {
      toasts?.show(
        AppToastMessage.problem(
          strings.appIconFailed,
          onRetry: () => unawaited(_pick(context, ref, choice)),
        ),
      );
    }
  }
}
