import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a new private link is made (MvpCalFeedNew): "Make a new
/// link?", what it means in a `callout` line in `text-muted`, then
/// `space-4` under it the plum Make a new link over a ghost Cancel,
/// `space-2` apart. Like every sheet it has the close button too.
///
/// Make a new link runs [make] and stays, working, until it lands, then
/// closes. Completes with what [make] said, true once the link is made and
/// false when it couldn't be; null for Cancel or any other way out of the
/// sheet.
Future<bool?> askToMakeNewLink(
  BuildContext context, {
  required Future<bool> Function() make,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<bool>(
    context: context,
    title: strings.calendarFeedNewLinkTitle,
    builder: (_) => _NewLinkBody(make: make),
  );
}

class _NewLinkBody extends StatefulWidget {
  const _NewLinkBody({required this.make});

  final Future<bool> Function() make;

  @override
  State<_NewLinkBody> createState() => _NewLinkBodyState();
}

class _NewLinkBodyState extends State<_NewLinkBody> {
  bool _making = false;

  Future<void> _make() async {
    if (_making) return;
    setState(() => _making = true);
    final made = await widget.make();
    if (!mounted) return;
    Navigator.of(context).pop(made);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    // While the new link is being made the sheet stays, so its answer
    // always reaches the screen (the scrim, a drag, the close button and
    // back wait too).
    return PopScope(
      canPop: !_making,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          Text(
            strings.calendarFeedNewLinkMessage,
            style: AppTextStyles.callout.copyWith(
              color: context.colors.textMuted,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space2,
            children: [
              AppButton(
                label: strings.calendarFeedNewLinkConfirm,
                loading: _making,
                loadingLabel: strings.calendarFeedNewLinkMaking,
                onPressed: _make,
              ),
              AppButton(
                label: strings.calendarFeedNewLinkCancel,
                size: AppButtonSize.medium,
                tone: AppButtonTone.ghost,
                onPressed: _making ? null : () => navigator.pop(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
