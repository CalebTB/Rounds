import 'birthday_models.dart';
import 'birthday_repository.dart';

/// A [BirthdayRepository] with nothing in it: no plans, notes or cards. The
/// app's until Part A wires the Supabase one into `birthdayRepositoryProvider`,
/// so Home and Crew draw as they did. Tests use the fake in
/// `test/support/fake_birthday_repository.dart`.
class NoBirthdayRepository implements BirthdayRepository {
  const NoBirthdayRepository();

  @override
  Future<List<BirthdayPlan>> openPlans(String groupId) async => const [];

  @override
  Future<BirthdayPlan> plan(String planId) async =>
      throw const BirthdayFailure(BirthdayProblem.notFound);

  @override
  Future<List<BirthdayNote>> notes(String planId) async => const [];

  @override
  Future<void> sign(String planId, String words) async =>
      throw const BirthdayFailure(BirthdayProblem.notFound);

  @override
  Future<List<HomeBirthday>> homeBirthdays(String groupId) async => const [];

  @override
  Future<List<BirthdayCard>> myCards() async => const [];

  @override
  Future<List<BirthdayCard>> cardsToday() async => const [];

  @override
  Future<void> markOpened(String planId) async {}
}
