import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/links/link_opener.dart';
import '../../core/links/link_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'money_words.dart';
import 'pay_links.dart';

/// One person's pay links (MvpSettle's "Pay Jordan with"): Venmo and Cash
/// App each with Open, Zelle with Copy, only the ones they gave, in a list
/// group under [label]. With none, one line says so in their place
/// (MvpMemberNoPay: "No pay links yet").
///
/// Open opens the link through `LinkOpener`, with [amountCents] and [note]
/// filled in when there is an amount (Caleb, Dec 1, decision 7); a link the
/// phone couldn't open says so in a problem toast with Retry. Copy puts the
/// Zelle handle on the phone's clipboard with a light haptic and shows the
/// toast (MvpSettleZelle: "Copied. Send Jordan $18 from your bank app.";
/// without an amount, "Copied").
///
/// With [enabled] false, as while offline, Open and Copy show their
/// disabled look and can't be tapped.
class PayLinksCard extends ConsumerWidget {
  const PayLinksCard({
    super.key,
    required this.name,
    required this.links,
    this.label,
    this.amountCents,
    this.note = '',
    this.enabled = true,
  });

  /// Their first name.
  final String name;
  final PayLinks links;

  /// The heading over the group, such as "Pay Jordan with".
  final String? label;

  /// What is owed, for the links and the Copy toast; null for none.
  final int? amountCents;

  /// What it is for, sent with Venmo's link.
  final String note;

  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    if (links.isEmpty) {
      return AppListGroup(
        label: label,
        children: [_NoLinksRow(name: name)],
      );
    }
    final venmo = links.venmoShown;
    final cashApp = links.cashAppShown;
    final zelle = links.zelle;
    return AppListGroup(
      label: label,
      children: [
        if (venmo != null)
          _LinkRow(
            mark: strings.settlePayVenmoMark,
            title: strings.settlePayVenmo,
            handle: venmo,
            action: strings.settlePayOpen,
            onTap: enabled
                ? () => _open(context, ref, strings.settlePayVenmo, _venmo)
                : null,
          ),
        if (cashApp != null)
          _LinkRow(
            mark: strings.settlePayCashAppMark,
            title: strings.settlePayCashApp,
            handle: cashApp,
            action: strings.settlePayOpen,
            onTap: enabled
                ? () => _open(context, ref, strings.settlePayCashApp, _cashApp)
                : null,
          ),
        if (zelle != null)
          _LinkRow(
            mark: strings.settlePayZelleMark,
            title: strings.settlePayZelle,
            handle: zelle,
            action: strings.settlePayCopy,
            onTap: enabled ? () => _copy(context, zelle) : null,
          ),
      ],
    );
  }

  Uri? _venmo() {
    final cents = amountCents;
    final handle = links.venmo;
    if (cents != null) return links.venmoPayLink(cents, note);
    return handle == null ? null : Uri.https('venmo.com', '/u/$handle');
  }

  Uri? _cashApp() {
    final cents = amountCents;
    final tag = links.cashApp;
    if (cents != null) return links.cashAppPayLink(cents);
    return tag == null ? null : Uri.https('cash.app', '/\$$tag');
  }

  void _open(
    BuildContext context,
    WidgetRef ref,
    String payApp,
    Uri? Function() link,
  ) {
    final uri = link();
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

  /// Opens [uri]; when the phone couldn't, [failed] shows in a problem
  /// toast whose Retry opens it again.
  static Future<void> _openOnce(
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

  Future<void> _copy(BuildContext context, String handle) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final cents = amountCents;
    final message = cents == null
        ? strings.settleZelleCopiedPlain
        : strings.settleZelleCopied(name, strings.amount(cents));
    await Clipboard.setData(ClipboardData(text: handle));
    unawaited(HapticFeedback.lightImpact());
    toasts?.show(AppToastMessage.confirm(message));
  }
}

/// One pay link: its letter tile, its name over the handle, and Open or
/// Copy, small and secondary (MvpSettle).
class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.mark,
    required this.title,
    required this.handle,
    required this.action,
    required this.onTap,
  });

  final String mark;
  final String title;
  final String handle;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // As a thing's `AppListRow`, but the name and the handle wrap rather
    // than end in "…", and a handle with no spaces, as an email is,
    // shrinks to fit its line rather than break (`WidestWordFits`).
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            title,
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          ),
        ),
        WidestWordFits(
          child: Text(
            handle,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              _MarkTile(mark),
              Expanded(
                child: TextAndEnd(
                  text: words,
                  end: AppButton(
                    label: action,
                    size: AppButtonSize.small,
                    tone: AppButtonTone.secondary,
                    onPressed: onTap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pay app's letter in `body-strong` on a `bg` tile with `radius-xs`, as
/// wide as a row avatar (MvpSettle's "V", "$" and "Z"). Screen readers
/// skip it; the row's name says which.
class _MarkTile extends StatelessWidget {
  const _MarkTile(this.mark);

  final String mark;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarSm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(AppRadii.radiusXs),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                mark,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one line in place of the rows when they gave no pay links
/// (MvpMemberNoPay): the link icon on its tile, "No pay links yet" in
/// `body` and `text-muted`, and who can add them in `footnote`.
class _NoLinksRow extends StatelessWidget {
  const _NoLinksRow({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            const AppRowIcon(AppIcons.link),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    strings.settleNoPayLinks,
                    style: AppTextStyles.body.copyWith(color: c.textMuted),
                  ),
                  Text(
                    strings.settleNoPayLinksDetail(name),
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
