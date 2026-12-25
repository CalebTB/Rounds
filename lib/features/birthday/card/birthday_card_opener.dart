import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/group_landing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../chat/chat_draft_offers.dart';
import '../../chat/chat_room.dart';
import '../../you/you_providers.dart';
import '../birthday_models.dart';
import '../birthday_providers.dart';
import '../birthday_repository.dart';
import 'birthday_card_stage.dart';

/// Opens a birthday card over what is on screen (Motion 49, Builds 13 to
/// 15): the envelope rises in the Window over the blurred app, Open it
/// opens the card, and the card closes back to where it was opened.
///
/// It plays the same from the envelope that comes up by itself on the
/// birthday (Part E, through the after-Home gate and its watch) and,
/// [fromWindow], from a tap on Home's card or a card on your profile: the
/// window rises, the envelope wobbles, and Open it opens the card.
///
/// Read through `birthdayCardOpenerProvider`, so the parts that open it
/// (E's envelope show, Home's card and Birthday cards) can put a fake in
/// its place in their tests.
class BirthdayCardOpener {
  const BirthdayCardOpener();

  /// Shows [planId]'s card and completes once it has closed, Later
  /// included. It reads the card itself, from today's cards first, then
  /// every card the signed-in person has; it shows nothing when [planId]
  /// is neither, or the cards can't be read.
  ///
  /// [place] says which of today's envelopes this is, 1-based, when cards
  /// came from two groups or more: "1 OF 2" takes the date's place
  /// (Decided 11). A card opened [fromWindow] shows no place. [rise] false
  /// has the envelope already up, with nothing rising, as What's new is
  /// at a cold start (Caleb, Dec 16).
  ///
  /// Open it tells the server the card was opened (`markOpened`), the
  /// first time only. A card from today ends with Say thanks, which
  /// closes it and opens that group's crew chat over Home with the thanks
  /// in its box, unsent (Builds 15).
  Future<void> open(
    BuildContext context,
    String planId, {
    bool fromWindow = false,
    ({int at, int of})? place,
    bool rise = true,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final repository = container.read(birthdayRepositoryProvider);
    // Keeps the profile read while the card is up, for the greeting.
    final profile = container.listen(youProfileProvider, (_, _) {});
    try {
      final found = await _find(repository, planId);
      if (found == null || !context.mounted) return;
      final name = await _firstName(container);
      if (!context.mounted) return;
      final (:card, :today) = found;
      final strings = AppLocalizations.of(context);
      final thanks = await showAppWindow<bool>(
        context: context,
        label: strings.birthdayCardFrom(card.groupName),
        rise: rise || fromWindow,
        builder: (context) => BirthdayCardStage(
          card: card,
          personName: name,
          place: fromWindow ? null : place,
          thanks: today,
          onOpened: () {
            if (!card.opened) _markOpened(repository, planId);
          },
        ),
      );
      if (thanks ?? false) {
        _sayThanks(container, card.groupId, strings.birthdayCardThanksDraft);
      }
    } finally {
      profile.close();
    }
  }

  /// [planId]'s card, and whether it came today; null when it is none of
  /// the signed-in person's, or the cards can't be read.
  static Future<({BirthdayCard card, bool today})?> _find(
    BirthdayRepository repository,
    String planId,
  ) async {
    try {
      for (final card in await repository.cardsToday()) {
        if (card.planId == planId) return (card: card, today: true);
      }
      for (final card in await repository.myCards()) {
        if (card.planId == planId) return (card: card, today: false);
      }
    } on BirthdayFailure {
      return null;
    }
    return null;
  }

  /// The signed-in person's first name, for "Happy birthday, Priya", or
  /// null when it can't be read: the greeting then leaves it out.
  static Future<String?> _firstName(ProviderContainer container) async {
    try {
      return (await container.read(youProfileProvider.future)).firstName;
    } on Object {
      return null;
    }
  }

  /// Tells the server, without holding the card up. A failure is let go:
  /// the next opening tells it again, as the card still reads unopened.
  static void _markOpened(BirthdayRepository repository, String planId) {
    unawaited(
      repository.markOpened(planId).onError<BirthdayFailure>((_, _) {}),
    );
  }

  /// Leaves [words] in [groupId]'s crew chat box and opens it over Home,
  /// selecting the group first when another is selected.
  static void _sayThanks(
    ProviderContainer container,
    String groupId,
    String words,
  ) {
    container
        .read(chatDraftOffersProvider)
        .offer(ChatRoom.group(groupId), words);
    final location = AppRoutes.crewChatOn(AppRoutes.home, groupId);
    if (!selectGroup(container.read, groupId, landOn: location)) {
      container.read(routerProvider).go(location);
    }
  }
}
