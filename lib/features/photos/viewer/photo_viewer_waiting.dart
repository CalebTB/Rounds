import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// The open photo before there is a photo to show: opened without its
/// tile, such as from a link, while its event's photos are read. The dark
/// ground with Close, and the loader, or what went wrong with Try again
/// ([failed], [onRetry]). No board draws it.
class PhotoViewerWaiting extends StatelessWidget {
  const PhotoViewerWaiting({
    super.key,
    required this.failed,
    required this.retrying,
    required this.onRetry,
    required this.onClose,
  });

  final bool failed;
  final bool retrying;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final run = ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;
    return FadeTransition(
      opacity: run.drive(CurveTween(curve: AppEasing.easeSettle)),
      child: ColoredBox(
        color: c.bg,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space4,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.topBar),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppIconButton(
                      icon: AppIcons.close,
                      semanticLabel: strings.photoOpenClose,
                      onPressed: onClose,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: failed
                    ? ErrorState(
                        title: strings.photoOpenLoadFailedTitle,
                        message: strings.photoOpenLoadFailedMessage,
                        onRetry: onRetry,
                        retrying: retrying,
                      )
                    : Center(
                        child: CirclesLoader(colors: MarkColors.on(c, c.bg)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
