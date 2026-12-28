import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../money/even_split.dart';
import '../money/money_words.dart';
import 'open_pass_split.dart';
import 'pass_cost.dart';
import 'pass_split_card.dart';
import 'pass_split_done_card.dart';
import 'pass_split_providers.dart';
import 'pass_split_screen.dart';

/// The offer to split what Rounds+ cost, on the thank-you
/// (V2PlusThanksSplit): "Split the cost?" with what each would pay, Split
/// it and Not this time.
///
/// Only the buyer sees it, while the server says the charge can be split,
/// in a group with someone to split with. It takes no room otherwise, and
/// opens in the page once the charge arrives. After a split, once the split
/// screen is all the way down, it glides into what was split
/// (`PassSplitDoneCard`, V2PlusThanksDone; Motion 70). Not this time folds
/// it away here and changes nothing else: the pass page still has its row.
class PassSplitOffer extends ConsumerStatefulWidget {
  const PassSplitOffer({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<PassSplitOffer> createState() => _PassSplitOfferState();
}

class _PassSplitOfferState extends ConsumerState<PassSplitOffer> {
  bool _notThisTime = false;

  /// The cards last shown, kept while each folds away.
  Widget _offer = const SizedBox.shrink();
  Widget _done = const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    final cost = ref.watch(shownPassCostProvider(groupId));
    final people = ref.watch(crewGroupProvider(groupId)).value?.members.length;
    final offers =
        cost != null &&
        cost.isOpen &&
        people != null &&
        people > 1 &&
        !_notThisTime;
    final done = cost != null && cost.isSplit;
    if (offers) _offer = _card(context, cost, people);
    if (done) _done = PassSplitDoneCard(cost: cost);
    return WhileShown(
      listen: livePassCostProvider(groupId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Unfold(
            open: offers,
            heightCurve: AppEasing.easeGlide,
            child: IgnorePointer(ignoring: !offers, child: _offer),
          ),
          Unfold(open: done, heightCurve: AppEasing.easeGlide, child: _done),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, PassCost cost, int people) {
    final strings = AppLocalizations.of(context);
    final split = EvenSplit(totalCents: cost.amountCents, count: people);
    return PassSplitCard(
      title: strings.passSplitOfferTitle,
      line: strings.passSplitOfferLine(
        strings.amount(cost.amountCents),
        people,
        strings.amount(split.each),
      ),
      onSplit: () => unawaited(
        openPassSplit(
          context,
          PassSplitStart(
            groupId: widget.groupId,
            chargeId: cost.chargeId,
            plan: cost.plan,
            amountCents: cost.amountCents,
          ),
        ),
      ),
      onNotThisTime: () => setState(() => _notThisTime = true),
    );
  }
}
