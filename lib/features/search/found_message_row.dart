import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'marked_text.dart';
import 'search_results.dart';
import 'search_words.dart';

/// A found message: who wrote it and when, two lines of its words with
/// what matched marked, and where it was written, the crew chat or an
/// event's chat by the event's name (V2SearchResults). Your own reads
/// "You".
class FoundMessageRow extends ConsumerWidget {
  const FoundMessageRow({
    super.key,
    required this.groupId,
    required this.message,
    required this.query,
    required this.onOpen,
  });

  final String groupId;
  final FoundMessage message;
  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone);
    final writerId = message.writerId;
    final writer = writerId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value?.member(writerId);
    final isYou =
        writerId != null && writerId == ref.watch(currentPersonProvider)?.id;
    final firstName = writer?.firstName ?? strings.searchMessageSomeone;
    final name = isYou ? strings.searchMessageYou : firstName;
    final when = strings.searchMessageWhen(
      message.writtenAt,
      zone,
      today,
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final where = message.eventTitle ?? strings.searchMessageCrewChat;
    final muted = AppTextStyles.caption.copyWith(color: c.textMuted);
    return Pressable(
      onTap: onOpen,
      semanticLabel: strings.searchMessageSpoken(
        name,
        when,
        message.body,
        where,
      ),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.space3,
            end: AppSpacing.space4,
            top: AppSpacing.space3,
            bottom: AppSpacing.space3,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space3,
            children: [
              AppAvatar(
                name: firstName,
                color: AvatarColor.forPerson(writerId ?? message.id),
                personId: writerId,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.space2,
                      children: [
                        Text(
                          name,
                          style: AppTextStyles.calloutStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                        Text(when, style: muted),
                      ],
                    ),
                    MarkedText(
                      message.body,
                      query: query,
                      style: AppTextStyles.body.copyWith(color: c.text),
                      maxLines: SearchAmounts.messageLines,
                    ),
                    Text(where, style: muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
