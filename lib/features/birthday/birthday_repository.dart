import 'birthday_models.dart';

export 'birthday_failure.dart';

/// Birthday plans, their notes and the cards they send (bday-1). Only this
/// knows `birthday_plans`, `birthday_card_notes` and their server
/// functions. Friends read plans and notes through row-level security; the
/// birthday person reads only their sent cards (`birthday_cards()`), never
/// a plan (Builds 2).
///
/// Every method throws a `BirthdayFailure` when it doesn't work.
abstract interface class BirthdayRepository {
  /// The open plans in [groupId] the signed-in person can see, soonest
  /// first: for the Crew tab's tiles and a friend's profile. Never their
  /// own.
  Future<List<BirthdayPlan>> openPlans(String groupId);

  /// One plan, open or in its 7 days after.
  ///
  /// Throws notFound when the caller can't see it.
  Future<BirthdayPlan> plan(String planId);

  /// [planId]'s notes so far, oldest first.
  Future<List<BirthdayNote>> notes(String planId);

  /// Signs [planId]'s card with [words], or changes the signed-in person's
  /// note (`sign_birthday_card`).
  ///
  /// Throws sent once the card has gone out (a first late note on the day
  /// is taken), and refused for empty or too-long words.
  Future<void> sign(String planId, String words);

  /// What Home shows above Coming up in [groupId] today, soonest first.
  Future<List<HomeBirthday>> homeBirthdays(String groupId);

  /// Every card sent to the signed-in person, newest first, for their
  /// profile's Birthday cards (Builds 19).
  Future<List<BirthdayCard>> myCards();

  /// The cards sent to the signed-in person today, one per group, for the
  /// envelope (Builds 13).
  Future<List<BirthdayCard>> cardsToday();

  /// Tells the server the birthday person opened [planId]'s card
  /// (`open_birthday_card`). Only the first opening is kept (Decided 13).
  Future<void> markOpened(String planId);
}
