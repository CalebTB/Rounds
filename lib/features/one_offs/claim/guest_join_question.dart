import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../invite/invite_link_outcome.dart';
import 'event_ticket.dart';
import 'guest_link.dart';

/// "Join Maya's housewarming?": what a guest link asks before it brings a
/// web answer into the app, laid out as an invite link's "Join The
/// Usuals?" is. It says who is hosting and what the others will see,
/// since joining shows them the person's name, photo and pay links. An
/// ended link's event has no name to give, so the question goes without.
class GuestJoinQuestion extends StatelessWidget {
  const GuestJoinQuestion({
    super.key,
    required this.link,
    required this.onJoin,
    required this.onNotNow,
  });

  final GuestLink link;
  final VoidCallback onJoin;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final title = link.title;
    final host = link.hostName;
    return InviteLinkOutcome(
      picture: const EventTicket(),
      title: title == null
          ? strings.guestJoinTitleNoName
          : strings.guestJoinTitle(title),
      message: host == null || host.isEmpty
          ? strings.guestJoinMessageNoHost
          : strings.guestJoinMessage(host),
      actions: [
        AppButton(
          label: strings.guestJoinConfirm,
          size: AppButtonSize.medium,
          onPressed: onJoin,
        ),
        AppButton(
          label: strings.guestJoinNotNow,
          size: AppButtonSize.medium,
          tone: AppButtonTone.quiet,
          onPressed: onNotNow,
        ),
      ],
    );
  }
}
