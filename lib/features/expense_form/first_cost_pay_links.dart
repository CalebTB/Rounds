import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../money/money_providers.dart';
import '../pay_links/pay_links_form.dart';
import '../pay_links/pay_links_providers.dart';
import '../pay_links/pay_links_sheet.dart';

/// What Add expense does after asking for pay links.
enum PayLinksStep {
  /// Add the cost.
  add,

  /// Add nothing: the sheet was closed without an answer.
  stop,

  /// "Save and add expense", and the links didn't save: say so, and add
  /// nothing yet.
  saveFailed,
}

/// Before the signed-in person's first cost on this phone with no pay
/// links saved, asks for them (MvpExpensePayLinks; "The first time
/// someone adds a cost with no pay links saved, a sheet asks for them. It
/// can be skipped."). "Save and add expense" saves what is typed in
/// [links] (nothing typed saves nothing); "Not now" saves nothing. Either
/// way the phone remembers they were asked, and the cost is added.
///
/// It asks only when their links are known to be empty
/// (`payLinksProvider`): while they load, or if they couldn't be read, the
/// cost is added without asking. With [retrySave] it doesn't ask again: it
/// saves [links] as typed, for the Retry of a save that failed.
Future<PayLinksStep> payLinksBeforeFirstCost(
  BuildContext context,
  WidgetRef ref,
  PayLinksForm links, {
  bool retrySave = false,
}) async {
  final me = ref.read(currentPersonProvider)?.id;
  if (me == null) return PayLinksStep.add;
  final store = ref.read(payLinksAskStoreProvider);
  var save = retrySave;
  if (!retrySave) {
    final saved = ref.read(payLinksProvider(me)).value;
    if (saved == null || !saved.isEmpty) return PayLinksStep.add;
    final asked = await store.asked(me).catchError((Object _) => true);
    if (asked || !context.mounted) return PayLinksStep.add;
    final answer = await askForPayLinks(context, links);
    if (answer == null) return PayLinksStep.stop;
    save = answer == PayLinksAnswer.save;
  }
  if (save && !links.isEmpty) {
    final saved = await links.save(ref.read(moneyRepositoryProvider));
    if (!saved) return PayLinksStep.saveFailed;
    ref.invalidate(payLinksProvider(me));
  }
  await store.markAsked(me).catchError((Object _) {});
  return PayLinksStep.add;
}
