import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../money/money_words.dart';
import 'chip_in_motion.dart';
import 'chip_in_row.dart';
import 'chip_in_share_tile.dart';
import 'chip_in_words.dart';
import 'data/chip_in_repository.dart';

/// The gift chip-in, above its pinned button (V2BdayChipIn; Builds 3): the
/// gift in `title-1`, `space-2` under the top bar; "Jordan's organising ·
/// example.com" in `footnote` and `text-muted`, which opens the gift's
/// link when it has one; `space-4` under it the amount in so far in
/// `amount`, "of $220 · $80 to go" in `callout` and `text-muted`, and the
/// bar `space-2` under that; "WHO'S IN · 5" in `overline`, `space-5` above
/// and `space-2` below, over everyone who has marked paid, two per row; and
/// "Priya can't see this. Rounds never moves the money." `space-2` under
/// them. Words sit `space-1` in from the margins, as the board has them.
///
/// The organiser with no pay links also gets the row that asks them to
/// add some ([onAddPayLinks], Decided 4).
///
/// When more comes in, as when the pay sheet closes after Mark as paid, it
/// plays Motion 33 · The chip-in fills: the bar grows, the amount, its
/// line and Who's in crossfade, and a new tile rises in.
class ChipInPage extends StatefulWidget {
  const ChipInPage({
    super.key,
    required this.chipIn,
    required this.personName,
    required this.myId,
    required this.onOpenLink,
    required this.onAddPayLinks,
  });

  final ChipIn chipIn;

  /// The birthday person's first name.
  final String personName;

  /// The signed-in person's id, for their tile's "You".
  final String? myId;

  /// Opens the gift's link, when it has one.
  final VoidCallback onOpenLink;
  final VoidCallback onAddPayLinks;

  @override
  State<ChipInPage> createState() => _ChipInPageState();
}

class _ChipInPageState extends State<ChipInPage> {
  /// Who came in since the chip-in was first shown: their tiles rise in.
  final _rising = <String>{};

  @override
  void didUpdateWidget(ChipInPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = {
      for (final share in oldWidget.chipIn.shares) share.personId,
    };
    for (final share in widget.chipIn.shares) {
      if (!before.contains(share.personId)) _rising.add(share.personId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final chipIn = widget.chipIn;
    final link = chipInLinkOf(chipIn);
    final open = link == null ? null : widget.onOpenLink;
    final organiser = Text(
      strings.chipInOrganiserLine(chipIn),
      style: AppTextStyles.footnote.copyWith(color: c.textMuted),
    );
    const inset = EdgeInsets.symmetric(horizontal: AppSpacing.space1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            0,
            AppSpacing.space1,
            AppSpacing.space1,
          ),
          child: Semantics(
            header: true,
            child: Text(
              chipIn.gift,
              style: AppTextStyles.title1.copyWith(color: c.text),
            ),
          ),
        ),
        Padding(
          padding: inset,
          child: open == null
              ? organiser
              : Semantics(
                  button: true,
                  link: true,
                  hint: strings.chipInOpenLink(siteOf(link!)),
                  child: Pressable(onTap: open, child: organiser),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space4,
            AppSpacing.space1,
            0,
          ),
          child: _Progress(chipIn: chipIn),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space5,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            child: ChipInSwapText(
              strings.chipInWhoIn(chipIn.shares.length).toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        if (chipIn.shares.isEmpty)
          Padding(
            padding: inset,
            child: Text(
              strings.chipInNobodyYet,
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
          )
        else
          AppTileGrid(
            tiles: [
              for (final share in chipIn.shares)
                RiseIn(
                  key: ValueKey(share.personId),
                  play: _rising.contains(share.personId),
                  after: chipInFillsAfter + AppDurations.durationFast,
                  distance: AppSpacing.space3,
                  length: AppDurations.durationBase,
                  child: ChipInShareTile(
                    share: share,
                    you: share.personId == widget.myId,
                  ),
                ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            0,
          ),
          child: Text(
            strings.chipInPrivate(widget.personName, AppConfig.appName),
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
        if (chipIn.youOrganise && chipIn.payLinks.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space4),
            child: AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  title: strings.chipInAddPayLinks,
                  onTap: widget.onAddPayLinks,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The amount in so far, its line and the bar, heard as one line.
class _Progress extends StatelessWidget {
  const _Progress({required this.chipIn});

  final ChipIn chipIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label:
          '${strings.chipInProgressLabel(strings.amount(chipIn.paidCents), strings.amount(chipIn.targetCents))}. ${strings.chipInOfLine(chipIn)}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChipInSwapText(
              strings.amount(chipIn.paidCents),
              style: AppTextStyles.amount.copyWith(color: c.text),
            ),
            ChipInSwapText(
              strings.chipInOfLine(chipIn),
              style: AppTextStyles.callout.copyWith(color: c.textMuted),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space2),
              child: ChipInBar(share: chipInShare(chipIn)),
            ),
          ],
        ),
      ),
    );
  }
}
