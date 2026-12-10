import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/links/event_links.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../one_offs_providers.dart';
import 'guest_link_actions.dart';
import 'new_link_line.dart';

/// The host's invite link card (V2OneOffHostGuests, Sprint 17), on top of
/// a one-off's Guests tab and a group event with guests' list: "Invite
/// link" over the link, Copy beside it, Share the link under them, and
/// "Anyone with the link can answer. Tap a guest to remove them, or make
/// a new link."
///
/// While the link is read its place is a skeleton line and the buttons
/// wait; when it can't be read the line says so and Copy becomes Try
/// again. Offline, Share and a new link are off; Copy still works on the
/// link already shown.
class GuestLinkCard extends ConsumerStatefulWidget {
  const GuestLinkCard({
    super.key,
    required this.eventId,
    required this.title,
    required this.online,
  });

  final String eventId;

  /// The event's title, for the shared message.
  final String title;
  final bool online;

  /// The link as the card shows it: "rounds.app/e/7KQ2X" on the domain,
  /// the whole link on the app's own scheme.
  static String shown(String code) {
    final link = EventLinks.build(code);
    return link.scheme == 'https' || link.scheme == 'http'
        ? '${link.host}${link.path}'
        : link.toString();
  }

  @override
  ConsumerState<GuestLinkCard> createState() => _GuestLinkCardState();
}

class _GuestLinkCardState extends ConsumerState<GuestLinkCard> {
  /// Share the link's button: where the iPad's share sheet points from.
  final _shareKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final eventId = widget.eventId;
    final title = widget.title;
    final online = widget.online;
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final link = ref.watch(eventLinkProvider(eventId));
    final code = link.value;
    final failed = link.hasError && !link.hasValue;
    final actions = GuestLinkActions(context, eventId: eventId);

    Rect? origin() {
      final box = _shareKey.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return null;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    final Widget value = code != null
        ? Text(
            GuestLinkCard.shown(code),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyStrong.copyWith(color: c.text),
          )
        : failed
        ? Text(
            strings.guestLinkLoadFailed,
            style: AppTextStyles.body.copyWith(color: c.textMuted),
          )
        : const SkeletonText(style: AppTextStyles.bodyStrong, widthFactor: 0.7);

    return AppCard(
      kind: AppCardKind.hero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [
          Row(
            spacing: AppSpacing.space3,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.guestLinkLabel,
                      style: AppTextStyles.label.copyWith(color: c.textSubtle),
                    ),
                    value,
                  ],
                ),
              ),
              if (failed)
                AppButton(
                  label: strings.guestLinkRetry,
                  size: AppButtonSize.small,
                  tone: AppButtonTone.secondary,
                  onPressed: () => ref.invalidate(eventLinkProvider(eventId)),
                )
              else
                AppButton(
                  label: strings.guestLinkCopy,
                  size: AppButtonSize.small,
                  tone: AppButtonTone.secondary,
                  onPressed: code == null
                      ? null
                      : () => unawaited(actions.copy(code)),
                ),
            ],
          ),
          KeyedSubtree(
            key: _shareKey,
            child: AppButton(
              label: strings.guestLinkShare,
              size: AppButtonSize.medium,
              icon: AppIcons.share,
              onPressed: code == null || !online
                  ? null
                  : () => unawaited(
                      actions.share(code, title: title, origin: origin()),
                    ),
            ),
          ),
          NewLinkLine(
            onNewLink: code == null || !online
                ? null
                : () => unawaited(actions.makeNew()),
          ),
        ],
      ),
    );
  }
}
