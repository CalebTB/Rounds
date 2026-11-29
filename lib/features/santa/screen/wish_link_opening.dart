import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/links/link_providers.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Opens a wish list's link tile in the phone's browser (screen build
/// notes, set 9). When the phone can't, a problem toast says so, with
/// Retry.
Future<void> openWishLink(BuildContext context, WidgetRef ref, Uri link) async {
  final toasts = ToastHost.maybeOf(context);
  final strings = AppLocalizations.of(context);
  final opener = ref.read(linkOpenerProvider);
  Future<void> open() async {
    if (await opener.open(link)) return;
    toasts?.show(
      AppToastMessage.problem(strings.santaLinkOpenFailed, onRetry: open),
    );
  }

  await open();
}
