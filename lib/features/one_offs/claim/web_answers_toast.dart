import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'web_answers_claim.dart';

/// Says in a toast how many events came over from the web after a sign-in
/// (Sprint 18, Builds line 10; `WebAnswersClaim`): "2 answers from the web
/// came over." Inside the tabs' toast host, so it shows as soon as the
/// tabs do, or as soon as the claim lands while they show. Said once.
class WebAnswersToast extends ConsumerStatefulWidget {
  const WebAnswersToast({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WebAnswersToast> createState() => _WebAnswersToastState();
}

class _WebAnswersToastState extends ConsumerState<WebAnswersToast> {
  @override
  void initState() {
    super.initState();
    // Claimed before the tabs showed: said once they have.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _say(ref.read(webAnswersClaimProvider)),
    );
  }

  void _say(int? count) {
    if (count == null || !mounted) return;
    final toasts = ToastHost.maybeOf(context);
    if (toasts == null) return;
    toasts.show(
      AppToastMessage.confirm(
        AppLocalizations.of(context).webAnswersCameOver(count),
      ),
    );
    ref.read(webAnswersClaimProvider.notifier).said();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(webAnswersClaimProvider, (_, count) => _say(count));
    return widget.child;
  }
}
