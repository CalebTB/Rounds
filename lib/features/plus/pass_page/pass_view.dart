import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../manage/pass_days.dart';
import '../manage/plus_on_chip.dart';
import '../manage/plus_yellow_line.dart';
import '../manage/test_pass_slot.dart';
import '../pass/group_pass.dart';
import '../store/plus_store_providers.dart';
import 'pass_buyer_card.dart';
import 'pass_details.dart';
import 'pass_has.dart';
import 'pass_title.dart';

/// What the pass page shows of [pass], one that is on: On beside the
/// title, or the day it ends once it won't renew; to its buyer, that Apple
/// couldn't take the payment (V2PlusPassGrace); who it is on; its rows;
/// what the group has; and at the foot who can change it, or what happens
/// after it ends once the buyer has left.
///
/// A phone that can't buy says nothing of Apple's page: no Manage, no Fix
/// it, and no line on who can change it (V2PlusDroidPass).
class PassView extends ConsumerWidget {
  const PassView({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.pass,
  });

  final String groupId;
  final String groupName;
  final GroupPass pass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final days = PassDays.of(context, ref);
    final store = ref.watch(plusStoreProvider);
    final until = pass.until;
    final grace = pass.state == PassState.grace;
    final ends = !grace && !pass.renews;
    final foot = _foot(strings, canBuy: store.canBuy);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PassTitle(
                    chip: ends && until != null
                        ? AppChip(
                            label: strings.plusPassEndsChip(days.short(until)),
                            tone: AppChipTone.pending,
                            compact: true,
                          )
                        : const PlusOnChip(),
                  ),
                  if (grace && pass.isBuyer && until != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.space3),
                      child: PlusYellowLine(
                        title: strings.plusPassGrace,
                        detail: strings.plusPassGraceDetail(days.short(until)),
                        action: strings.plusPassFix,
                        onAction: store.canBuy
                            ? () => unawaited(store.manage())
                            : null,
                      ),
                    ),
                  PassBuyerCard(pass: pass, days: days),
                  PassDetails(groupId: groupId, pass: pass, days: days),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space5),
                    child: PassHas(groupId: groupId, groupName: groupName),
                  ),
                  if (foot != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space1,
                        AppSpacing.space3,
                        AppSpacing.space1,
                        0,
                      ),
                      child: Text(
                        foot,
                        style: AppTextStyles.footnote.copyWith(
                          color: context.colors.textMuted,
                        ),
                      ),
                    ),
                  TestPassSlot(groupId: groupId),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  String? _foot(AppLocalizations strings, {required bool canBuy}) {
    if (pass.isBuyer) return null;
    if (!pass.buyerInGroup) return strings.plusPassAfter;
    final name = pass.buyerName;
    return canBuy && name != null ? strings.plusPassOnlyBuyer(name) : null;
  }
}
