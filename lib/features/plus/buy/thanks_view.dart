import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../crew/crew_group.dart';
import '../../pass_split/pass_split_offer.dart';
import 'buy_header.dart';
import 'buy_pull.dart';
import 'buy_sheet.dart';
import 'thanks_confetti.dart';
import 'thanks_faces.dart';
import 'thanks_first_things.dart';
import 'thanks_grows.dart';

/// "This round's on you" (V2PlusThanks), which the Buy screen turns into
/// once Rounds+ is on: everyone's faces on the plum under confetti, and on
/// the sheet the split offer (plus-3), good first things, where the group
/// sees who pays, and Done.
///
/// Motion 67: the plum grows down from [growsFrom], where the sheet was,
/// the words fade in, the confetti falls and the faces pop in one after
/// another, with one light tap as they start. With Reduce Motion on all of
/// it is there from the start, and the Buy screen fades out over it.
class ThanksView extends StatelessWidget {
  const ThanksView({
    super.key,
    required this.groupId,
    required this.group,
    required this.myId,
    required this.growsFrom,
    required this.pull,
    required this.onClose,
    required this.onGo,
  });

  final String groupId;

  /// Null until the group is read.
  final CrewGroup? group;
  final String? myId;

  /// How tall the plum was, down to the sheet.
  final double growsFrom;
  final BuyPull pull;
  final VoidCallback onClose;

  /// Closes the screen, then opens a page on the tab under it.
  final ThanksGo onGo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final group = this.group;
    final id = myId;
    final me = id == null ? null : group?.member(id);
    return LayoutBuilder(
      builder: (context, room) => BuyScroll(
        pull: pull,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: room.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BuyGround(
                  child: ThanksGrows(
                    from: growsFrom,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: ThanksConfetti()),
                        _Head(
                          group: group,
                          myId: myId,
                          strings: strings,
                          onClose: onClose,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: BuySheet(
                    child: _FadesIn(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.space4,
                          AppSpacing.space6,
                          AppSpacing.space4,
                          MediaQuery.viewPaddingOf(context).bottom +
                              AppSpacing.space2,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PassSplitOffer(groupId: groupId),
                            ThanksFirstThings(groupId: groupId, onGo: onGo),
                            if (me != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.space1,
                                ),
                                child: Text(
                                  strings.plusBuyThanksFoot(me.firstName),
                                  style: AppTextStyles.footnote.copyWith(
                                    color: c.textMuted,
                                  ),
                                ),
                              ),
                            const Expanded(
                              child: SizedBox(height: AppSpacing.space6),
                            ),
                            AppButton(
                              label: strings.plusBuyDone,
                              onPressed: onClose,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({
    required this.group,
    required this.myId,
    required this.strings,
    required this.onClose,
  });

  final CrewGroup? group;
  final String? myId;
  final AppLocalizations strings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final group = this.group;
    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.viewPaddingOf(context).top,
        bottom: AppSpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          BuyBar(end: BuyClose(onClose: onClose)),
          Padding(
            padding: BuyBar.words,
            child: _FadesIn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space1,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: WidestWordFits(
                      child: Text.rich(
                        TextSpan(
                          text: '${strings.plusBuyThanksTitle}\n',
                          children: [
                            TextSpan(
                              text: strings.plusBuyThanksTitleEnd,
                              style: AppTextStyles.display.copyWith(
                                color: c.sunny,
                              ),
                            ),
                          ],
                        ),
                        style: AppTextStyles.display.copyWith(color: c.onPlum),
                      ),
                    ),
                  ),
                  Text(
                    group == null
                        ? ''
                        : strings.plusBuyThanksWho(
                            group.members.length,
                            group.name,
                          ),
                    style: AppTextStyles.callout.copyWith(color: c.onPlumMuted),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: BuyBar.words.copyWith(top: AppSpacing.space6),
            child: ThanksFaces(group: group, myId: myId),
          ),
        ],
      ),
    );
  }
}

/// In from clear over `duration-fast`, as the big title changes (Motion
/// 67). With Reduce Motion on it is there from the start.
class _FadesIn extends StatelessWidget {
  const _FadesIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(begin: ReduceMotion.isOn(context) ? 1 : 0, end: 1),
    duration: AppDurations.durationFast,
    curve: AppEasing.easeSettle,
    builder: (context, shown, child) => Opacity(opacity: shown, child: child),
    child: child,
  );
}
