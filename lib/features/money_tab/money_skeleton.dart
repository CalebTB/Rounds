import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/balance.dart';
import '../money/money_words.dart';
import 'activity_end.dart';
import 'activity_row.dart';
import 'money_totals.dart';

/// The Money tab while its first load runs (Loading README, Skeleton): the
/// two totals' cards with blocks for their words (`MoneyTotals.skeleton`),
/// a group of balance rows, the "Activity" heading as a block, as
/// MvpHomeLoading draws its headings, and Activity's rows, shown only once
/// the wait passes the quiet start. Screen readers hear "Loading" once.
///
/// It can't know how many balances there are, or whether the tab will be
/// all square or have no costs at all: it holds the shape of MvpMoney with
/// one row a side. Each row holds the size of a real one with sample words
/// (`SkeletonList.holds`), so it wraps where they wrap at large text sizes.
class MoneySkeleton extends StatelessWidget {
  const MoneySkeleton({super.key});

  /// Enough Activity rows to fill a phone.
  static const _activityRows = 3;

  /// Balance rows: one under You owe and one under Owed to you.
  static const _balanceRows = 2;

  /// A held row's tap. Never shown.
  static void _opensNothing() {}

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final sample = strings.amount(0);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.space3,
                bottom: AppSpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const QuietStart(
                    child: ExcludeSemantics(child: MoneyTotals.skeleton()),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space5),
                    child: SkeletonList(
                      rows: _balanceRows,
                      holds: BalanceRow(
                        leading: const SkeletonBlock.circle(
                          size: AppSizes.avatarSm,
                        ),
                        title: strings.moneyTabYouOweHeading,
                        subtitle: strings.moneyTabActivityHeading,
                        amount: sample,
                        owedToYou: false,
                        action: AppButton(
                          label: strings.moneyTabPay,
                          size: AppButtonSize.small,
                          onPressed: _opensNothing,
                        ),
                        onTap: _opensNothing,
                      ),
                    ),
                  ),
                  QuietStart(
                    child: ExcludeSemantics(
                      child: AppSectionHeading.skeleton(
                        strings.moneyTabActivityHeading,
                      ),
                    ),
                  ),
                  SkeletonList(
                    rows: _activityRows,
                    avatars: false,
                    holds: ActivityRow(
                      note: strings.moneyTabActivityHeading,
                      detail: strings.moneyTabActivityDetail(
                        strings.moneyTabActivityHeading,
                        sample,
                      ),
                      end: ActivityEnd.of(
                        _sampleCost,
                        me: '',
                        nameOf: (_) => '',
                        strings: strings,
                      ),
                      onOpen: _opensNothing,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A settled cost, for the size of an Activity row with a "Paid" chip:
/// never shown.
final _sampleCost = ActivityItem(
  expenseId: '',
  eventId: '',
  eventTitle: '',
  payerId: '',
  payerName: '',
  amountCents: 0,
  note: '',
  createdAt: DateTime.utc(2000),
  peopleCount: 0,
  myShareCents: null,
  myPaidAt: null,
  owedToMeCents: 0,
  unpaidPersonIds: const [],
);
