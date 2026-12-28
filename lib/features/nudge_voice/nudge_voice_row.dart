import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/config/group_shows_plus.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'nudge_voice.dart';
import 'nudge_voice_providers.dart';

/// Nudge voice in the owner's Group settings, right under Nudges
/// (V2NudgeVoiceRow): "How nudges sound." under it, and the voice's name
/// before its chevron. It opens the page over the Group settings it is on.
///
/// It is there only while the group has Rounds+ (`groupShowsPlusProvider`):
/// a group without it never hears of voices (hidden-plan.md). It opens
/// under the rows above once its voice is known (`Unfold`), and folds away
/// when Rounds+ ends, keeping its words as it goes. If the voice can't be
/// read the row still comes, with no name, and its page can try again.
class NudgeVoiceRow extends ConsumerStatefulWidget {
  const NudgeVoiceRow({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<NudgeVoiceRow> createState() => _NudgeVoiceRowState();
}

class _NudgeVoiceRowState extends ConsumerState<NudgeVoiceRow> {
  NudgeVoice? _voice;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final groupId = widget.groupId;
    final plus = ref.watch(groupShowsPlusProvider(groupId)).value ?? false;
    // A free group's voice is never asked for.
    final read = plus ? ref.watch(nudgeVoiceProvider(groupId)) : null;
    _voice = read?.value ?? _voice;
    final voice = _voice;
    return WhileShown(
      listen: liveGroupLimitsProvider(groupId),
      child: Unfold(
        open: read != null && (voice != null || read.hasError),
        // The line over a row is drawn on the row above's last pixel, which
        // Unfold cuts away: this leaves it that pixel.
        child: Padding(
          padding: EdgeInsets.only(
            top: 1 / MediaQuery.devicePixelRatioOf(context),
          ),
          child: AppListRow(
            title: strings.nudgeVoiceTitle,
            subtitle: strings.nudgeVoiceDetail,
            kind: AppListRowKind.setting,
            trailing: voice == null ? null : AppRowValue(voice.label(strings)),
            onTap: () => unawaited(
              context.push(
                AppRoutes.nudgeVoiceOver(
                  GoRouterState.of(context).matchedLocation,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
