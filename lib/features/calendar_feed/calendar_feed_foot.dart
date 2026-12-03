import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'calendar_feed_controller.dart';
import 'calendar_feed_new_link_sheet.dart';

/// Calendar feed's foot (MvpCalFeed): "Anyone with this link can see your
/// plans, so keep it to yourself." in `footnote` and `text-muted`, inset
/// `space-4`, ending in the link Make a new link in `label` and `text`,
/// underlined, as the board draws it, inline, so it wraps with the
/// sentence at every text size.
///
/// Make a new link asks first (`askToMakeNewLink`), whose button makes it:
/// the new link shows in the link row and a toast says the old one no
/// longer works. When it can't be made, a problem toast says so, the old
/// link stays, and Retry makes it without asking again. Offline, the link
/// is in `text-subtle` and can't be tapped, as every change is (Sprint
/// 10).
class CalendarFeedFoot extends ConsumerStatefulWidget {
  const CalendarFeedFoot({super.key});

  @override
  ConsumerState<CalendarFeedFoot> createState() => _CalendarFeedFootState();
}

class _CalendarFeedFootState extends ConsumerState<CalendarFeedFoot> {
  late final _tap = TapGestureRecognizer()..onTap = _ask;

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  void _ask() {
    unawaited(_askThenMake());
  }

  Future<void> _askThenMake() async {
    final controller = ref.read(calendarFeedProvider.notifier);
    final toasts = ToastHost.of(context);
    final strings = AppLocalizations.of(context);
    final made = await askToMakeNewLink(context, make: controller.replaceLink);
    if (made == null) return;
    _say(made, controller, toasts, strings);
  }

  /// Says how a new link went; Retry makes it again.
  static void _say(
    bool made,
    CalendarFeedController controller,
    ToastController toasts,
    AppLocalizations strings,
  ) {
    if (made) {
      toasts.show(AppToastMessage.confirm(strings.calendarFeedNewLinkMade));
      return;
    }
    toasts.show(
      AppToastMessage.problem(
        strings.calendarFeedNewLinkFailed,
        onRetry: () => unawaited(
          controller.replaceLink().then(
            (again) => _say(again, controller, toasts, strings),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final online = ref.watch(isOnlineProvider).value ?? true;
    final linkColor = online ? c.text : c.textSubtle;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Text.rich(
        TextSpan(
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          children: [
            TextSpan(text: '${strings.calendarFeedPrivate} '),
            TextSpan(
              text: strings.calendarFeedNewLink,
              recognizer: online ? _tap : null,
              style: AppTextStyles.label.copyWith(
                color: linkColor,
                decoration: TextDecoration.underline,
                decorationColor: linkColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
