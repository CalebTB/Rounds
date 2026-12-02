import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/link_opener.dart';
import '../../core/links/link_providers.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'money_words.dart';
import 'pay_links.dart';

/// The links Open opens and what Copy copies, on a person's pay links
/// (`PayLinksCard`).
extension PayLinkTargets on PayLinks {
  /// Venmo with [amountCents] and [note] filled in when there is an amount
  /// (Caleb, Dec 1, decision 7), or their Venmo page when there isn't.
  Uri? venmoOpenLink(int? amountCents, String note) {
    final handle = venmo;
    if (amountCents != null) return venmoPayLink(amountCents, note);
    return handle == null ? null : Uri.https('venmo.com', '/u/$handle');
  }

  /// Cash App with [amountCents] filled in when there is an amount, or
  /// their Cash App page when there isn't.
  Uri? cashAppOpenLink(int? amountCents) {
    final tag = cashApp;
    if (amountCents != null) return cashAppPayLink(amountCents);
    return tag == null ? null : Uri.https('cash.app', '/\$$tag');
  }
}

/// Open: opens [uri] through `LinkOpener`; a link the phone couldn't open
/// says so in a problem toast, naming [payApp], whose Retry opens it again.
void openPayLink(BuildContext context, WidgetRef ref, String payApp, Uri? uri) {
  if (uri == null) return;
  unawaited(
    _openOnce(
      ref.read(linkOpenerProvider),
      uri,
      ToastHost.maybeOf(context),
      AppLocalizations.of(context).settlePayOpenFailed(payApp),
    ),
  );
}

/// Opens [uri]; when the phone couldn't, [failed] shows in a problem toast
/// whose Retry opens it again.
Future<void> _openOnce(
  LinkOpener opener,
  Uri uri,
  ToastController? toasts,
  String failed,
) async {
  if (await opener.open(uri)) return;
  toasts?.show(
    AppToastMessage.problem(
      failed,
      onRetry: () {
        toasts.hide();
        unawaited(_openOnce(opener, uri, toasts, failed));
      },
    ),
  );
}

/// Copy: puts [name]'s Zelle [handle] on the phone's clipboard with a
/// light haptic and shows the toast (MvpSettleZelle: "Copied. Send Jordan
/// $18 from your bank app."; without [amountCents], "Copied").
Future<void> copyZelle(
  BuildContext context, {
  required String name,
  required String handle,
  required int? amountCents,
}) async {
  final strings = AppLocalizations.of(context);
  final toasts = ToastHost.maybeOf(context);
  final message = amountCents == null
      ? strings.settleZelleCopiedPlain
      : strings.settleZelleCopied(name, strings.amount(amountCents));
  await Clipboard.setData(ClipboardData(text: handle));
  unawaited(HapticFeedback.lightImpact());
  toasts?.show(AppToastMessage.confirm(message));
}
