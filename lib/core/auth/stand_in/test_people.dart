/// One of the seven test people the "Sign in as" list offers.
///
/// Each is a real Supabase account made by `supabase/seed.sql`. A test
/// checks this list against the seed, so the two can't drift.
class TestPerson {
  const TestPerson({
    required this.id,
    required this.firstName,
    required this.email,
  });

  final String id;
  final String firstName;
  final String email;
}

/// In the seed's order. Sprint 4 removes this file with the stand-in.
const testPeople = [
  TestPerson(
    id: '00000000-0000-4000-8000-000000000001',
    firstName: 'Sam',
    email: 'sam@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000002',
    firstName: 'Jordan',
    email: 'jordan@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000003',
    firstName: 'Alex',
    email: 'alex@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000004',
    firstName: 'Riley',
    email: 'riley@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000005',
    firstName: 'Casey',
    email: 'casey@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000006',
    firstName: 'Morgan',
    email: 'morgan@example.test',
  ),
  TestPerson(
    id: '00000000-0000-4000-8000-000000000007',
    firstName: 'Taylor',
    email: 'taylor@example.test',
  ),
];
