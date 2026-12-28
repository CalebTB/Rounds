import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/sheet/app_sheet_route.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What the open photo's menu was confirmed for.
enum PhotoMenuChoice { makeCover, stopCover, remove, report }

/// The open photo's menu (V2PhotoMenuOwn, V2PhotoMenu, V2PhotoMenuOther):
/// [title] says whose photo it is over [when], then Report photo, when
/// [canReport], over Remove photo, when [canRemove], in `danger` and
/// last.
///
/// For the event's host ([canSetCover], photos-2) Make it the event cover
/// comes first (V2PhotoMenuCover), or Stop using as cover on the one that
/// [isCover] (V2PhotoMenuCovered), which says so in place of [when], and
/// that removing it takes the cover too. Either is done on the tap.
///
/// Report and Remove ask first: the choice turns the same sheet into its question (Motion 55, "The menu
/// becomes the question", a fade in `durationFast`): "Remove this photo?"
/// (V2PhotoRemove) or "Report this photo?" with [reportMessage]
/// (V2PhotoReport), each with its confirm button over a ghost Cancel.
/// Completes with the choice once it is confirmed, and null for Cancel and
/// every other way out.
Future<PhotoMenuChoice?> showPhotoMenu(
  BuildContext context, {
  required String title,
  required String when,
  required bool canRemove,
  required bool canReport,
  required String reportMessage,
  bool canSetCover = false,
  bool isCover = false,
}) {
  final strings = AppLocalizations.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final asked = ValueNotifier<PhotoMenuChoice?>(null);
  return navigator.push(
    _PhotoMenuRoute(
      asked: asked,
      menuTitle: title,
      when: isCover ? strings.eventCoverIs : when,
      strings: strings,
      builder: (_) => _PhotoMenuBody(
        asked: asked,
        canRemove: canRemove,
        canReport: canReport,
        reportMessage: reportMessage,
        canSetCover: canSetCover,
        isCover: isCover,
      ),
      reduceMotion: ReduceMotion.isOn(context),
      scrim: context.colors.scrim,
      dismissLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

/// The sheet's route: a Rounds sheet whose header follows what has been
/// asked, the menu's while nothing has.
class _PhotoMenuRoute extends AppSheetRoute<PhotoMenuChoice> {
  _PhotoMenuRoute({
    required this.asked,
    required this.menuTitle,
    required this.when,
    required this.strings,
    required super.builder,
    required super.reduceMotion,
    required super.scrim,
    required super.dismissLabel,
    super.themes,
  }) : super(title: menuTitle, subtitle: when) {
    asked.addListener(changedExternalState);
  }

  final ValueNotifier<PhotoMenuChoice?> asked;
  final String menuTitle;
  final String when;
  final AppLocalizations strings;

  @override
  String get title => switch (asked.value) {
    null || PhotoMenuChoice.makeCover || PhotoMenuChoice.stopCover => menuTitle,
    PhotoMenuChoice.remove => strings.photoOpenRemoveTitle,
    PhotoMenuChoice.report => strings.photoOpenReportTitle,
  };

  @override
  String? get subtitle => asked.value == null ? when : null;

  @override
  void dispose() {
    asked.dispose();
    super.dispose();
  }
}

class _PhotoMenuBody extends StatelessWidget {
  const _PhotoMenuBody({
    required this.asked,
    required this.canRemove,
    required this.canReport,
    required this.reportMessage,
    required this.canSetCover,
    required this.isCover,
  });

  final ValueNotifier<PhotoMenuChoice?> asked;
  final bool canRemove;
  final bool canReport;
  final String reportMessage;
  final bool canSetCover;
  final bool isCover;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ValueListenableBuilder<PhotoMenuChoice?>(
      valueListenable: asked,
      builder: (context, choice, _) => AnimatedSize(
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
        alignment: Alignment.topCenter,
        child: KeptSwitcher(
          duration: AppDurations.durationFast,
          switchInCurve: AppEasing.easeSettle,
          switchOutCurve: AppEasing.easeSettle,
          // The one going out keeps its own size while it fades.
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            fit: StackFit.passthrough,
            children: [...previous, ?current],
          ),
          child: switch (choice) {
            null ||
            PhotoMenuChoice.makeCover ||
            PhotoMenuChoice.stopCover => AppSheetActions(
              key: const ValueKey<PhotoMenuChoice?>(null),
              actions: [
                if (canSetCover)
                  AppSheetAction(
                    label: isCover
                        ? strings.eventCoverStop
                        : strings.eventCoverMake,
                    icon: AppIcons.star,
                    onTap: () => Navigator.of(context).pop(
                      isCover
                          ? PhotoMenuChoice.stopCover
                          : PhotoMenuChoice.makeCover,
                    ),
                  ),
                if (canReport)
                  AppSheetAction(
                    label: strings.photoOpenReport,
                    icon: AppIcons.flag,
                    onTap: () => asked.value = PhotoMenuChoice.report,
                  ),
                if (canRemove)
                  AppSheetAction(
                    label: strings.photoOpenRemove,
                    detail: isCover ? strings.eventCoverGoesToo : null,
                    icon: AppIcons.trash,
                    destructive: true,
                    onTap: () => asked.value = PhotoMenuChoice.remove,
                  ),
              ],
            ),
            PhotoMenuChoice.remove => _Question(
              key: ValueKey(choice),
              message: strings.photoOpenRemoveMessage,
              confirmLabel: strings.photoOpenRemove,
              tone: AppButtonTone.danger,
              choice: choice,
            ),
            PhotoMenuChoice.report => _Question(
              key: ValueKey(choice),
              message: reportMessage,
              confirmLabel: strings.photoOpenReport,
              tone: AppButtonTone.primary,
              choice: choice,
            ),
          },
        ),
      ),
    );
  }
}

/// The question a choice turns the menu into: what it does, in `callout`
/// and `text-muted`, then `space-4` under it the confirm button over a
/// ghost Cancel, `space-2` apart, as every ask-first sheet has them.
class _Question extends StatelessWidget {
  const _Question({
    super.key,
    required this.message,
    required this.confirmLabel,
    required this.tone,
    required this.choice,
  });

  final String message;
  final String confirmLabel;
  final AppButtonTone tone;
  final PhotoMenuChoice choice;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space4,
      children: [
        Text(
          message,
          style: AppTextStyles.callout.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: confirmLabel,
              tone: tone,
              onPressed: () => Navigator.of(context).pop(choice),
            ),
            AppButton(
              label: AppLocalizations.of(context).photoOpenCancel,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ],
    );
  }
}
