import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/links/link_opener.dart';
import '../../../core/links/link_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/settings_providers.dart';
import '../pass/group_pass.dart';
import 'buy_state.dart';

/// The words under the button, in `caption`, centred (V2PlusBuy): how
/// [BuyState.plan] renews and who takes the payment, with Terms and Privacy
/// opening the website's pages as Settings' rows do; or, for a paid Rounds+
/// on its way, where to get help (V2PlusBuySlow).
///
/// A page the app config doesn't have is left out, as its row in Settings
/// is.
class BuySmallPrint extends ConsumerWidget {
  const BuySmallPrint({super.key, required this.state});

  final BuyState state;

  /// Whether [state] has any.
  static bool shows(BuyState state) => switch (state.phase) {
    BuyPhase.selling || BuyPhase.paying => switch (state.prices) {
      BuyPrices.asking || BuyPrices.here => true,
      BuyPrices.unreachable || BuyPrices.refused => false,
    },
    BuyPhase.slow => true,
    BuyPhase.waiting ||
    BuyPhase.taken ||
    BuyPhase.onlyIphone ||
    BuyPhase.thanks => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final links = ref.watch(settingsLinksProvider);
    if (state.phase == BuyPhase.slow) {
      return _Print(strings.plusBuySlowHelp(links.helpEmail));
    }
    final renews = switch (state.plan) {
      PassPlan.yearly => strings.plusBuyRenewsYearly,
      PassPlan.monthly => strings.plusBuyRenewsMonthly,
    };
    final pages = [
      if (links.termsPage case final page?) (strings.plusBuyTerms, page),
      if (links.privacyPage case final page?) (strings.plusBuyPrivacy, page),
    ];
    final said = switch (pages) {
      [(final terms, _), (final privacy, _)] => strings.plusBuyPages(
        terms,
        privacy,
      ),
      [(final only, _)] => only,
      _ => null,
    };
    return _Print(
      said == null ? renews : '$renews $said',
      pages: pages,
      onOpen: (page) => _open(context, ref.read(linkOpenerProvider), page),
    );
  }

  /// Opens [page], and says so with a way to try again when the phone
  /// couldn't, as Settings does.
  static void _open(BuildContext context, LinkOpener opener, Uri page) {
    final toasts = ToastHost.of(context);
    final failed = AppLocalizations.of(context).settingsOpenFailed;
    Future<void> run() async {
      if (await opener.open(page)) return;
      toasts.show(AppToastMessage.problem(failed, onRetry: run));
    }

    unawaited(run());
  }
}

/// [words], with the name of each of [pages], where it comes last,
/// underlined and opening it.
class _Print extends StatefulWidget {
  const _Print(this.words, {this.pages = const [], this.onOpen});

  final String words;
  final List<(String, Uri)> pages;
  final ValueChanged<Uri>? onOpen;

  @override
  State<_Print> createState() => _PrintState();
}

class _PrintState extends State<_Print> {
  final _taps = <Uri, TapGestureRecognizer>{};

  TapGestureRecognizer _tapFor(Uri page) =>
      (_taps[page] ??= TapGestureRecognizer())
        ..onTap = () => widget.onOpen?.call(page);

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final spans = <TextSpan>[];
    var from = 0;
    for (final (name, page) in widget.pages) {
      final at = widget.words.lastIndexOf(name);
      if (at < from) continue;
      spans
        ..add(TextSpan(text: widget.words.substring(from, at)))
        ..add(
          TextSpan(
            text: name,
            style: AppTextStyles.caption.copyWith(
              color: c.text,
              decoration: TextDecoration.underline,
              decorationColor: c.text,
            ),
            recognizer: _tapFor(page),
          ),
        );
      from = at + name.length;
    }
    spans.add(TextSpan(text: widget.words.substring(from)));
    return WidestWordFits(
      child: Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: c.textMuted),
      ),
    );
  }
}
