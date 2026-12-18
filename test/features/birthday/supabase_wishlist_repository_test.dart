// The wishlist repository's requests (bday-2, Part A), against a stand-in
// for Supabase's REST API: which table or server function each method
// calls and with what, how a wish and its state are read, and how each
// server error code becomes a problem the screens can word. The server's
// own rules are in supabase/tests/wishlist_access_test.sql.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/wishlist/data/supabase_wishlist_repository.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';

import '../../support/fake_postgrest.dart';

const plan = 'aaaaaaaa-0000-4000-8000-000000000001';
const mixer = 'bbbbbbbb-0000-4000-8000-000000000001';
const shoes = 'bbbbbbbb-0000-4000-8000-000000000002';
const camera = 'bbbbbbbb-0000-4000-8000-000000000003';

Matcher failsWith(WishlistProblem problem) => throwsA(
  isA<WishlistFailure>().having((f) => f.problem, 'problem', problem),
);

Map<String, Object?> row(String id, String? name, {String? state}) => {
  'id': id,
  'name': name,
  'url': 'https://www.example.com/$id',
  'state': ?state,
};

void main() {
  late FakePostgrest server;
  late SupabaseWishlistRepository wishlist;

  setUp(() async {
    server = await FakePostgrest.start();
    wishlist = SupabaseWishlistRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest only() => server.seen.single;

  group('the owner', () {
    test('reads their own list in their order, from the table', () async {
      server.answer = (_) =>
          (status: 200, body: [row(mixer, 'Stand mixer'), row(shoes, null)]);
      final wishes = await wishlist.mine();

      expect(only().method, 'GET');
      expect(only().target, 'wishlist_items');
      expect(only().query['select'], 'id,name,url');
      expect(only().query['order'], 'position.asc.nullslast');
      expect(only().query.containsKey('user_id'), isFalse);
      expect(wishes, [
        const Wish(
          id: mixer,
          url: 'https://www.example.com/$mixer',
          name: 'Stand mixer',
        ),
        const Wish(id: shoes, url: 'https://www.example.com/$shoes'),
      ]);
      expect(wishes.first.site, 'example.com');
    });

    test('adds a link with only its name and url', () async {
      server.answer = (_) => (status: 201, body: row(mixer, 'Stand mixer'));
      final wish = await wishlist.add(
        url: 'https://www.example.com/$mixer',
        name: 'Stand mixer',
      );

      expect(only().method, 'POST');
      expect(only().target, 'wishlist_items');
      expect(only().body, {
        'url': 'https://www.example.com/$mixer',
        'name': 'Stand mixer',
      });
      expect(wish.id, mixer);
    });

    test('changes one link by its id', () async {
      server.answer = (_) => (status: 200, body: row(mixer, null));
      final wish = await wishlist.change(
        mixer,
        url: 'https://www.example.com/$mixer',
      );

      expect(only().method, 'PATCH');
      expect(only().query['id'], 'eq.$mixer');
      expect(only().body, {
        'url': 'https://www.example.com/$mixer',
        'name': null,
      });
      expect(wish.name, isNull);
    });

    test('removes one link by its id', () async {
      server.answer = (_) => (status: 204, body: null);
      await wishlist.remove(mixer);

      expect(only().method, 'DELETE');
      expect(only().query['id'], 'eq.$mixer');
    });

    test('an eleventh link, or one the server refuses, is refused', () async {
      server.answer = (_) => postgrestError('23514');
      expect(
        wishlist.add(url: 'https://example.com/11'),
        failsWith(WishlistProblem.refused),
      );
    });

    test('a change to a link that is gone is wishNotFound', () async {
      server.answer = (_) => postgrestError('PGRST116', status: 406);
      expect(
        wishlist.change(mixer, url: 'https://example.com'),
        failsWith(WishlistProblem.wishNotFound),
      );
    });
  });

  group('a friend', () {
    test(
      'reads a plan\'s wishes and their states through plan_wishlist',
      () async {
        server.answer = (_) => (
          status: 200,
          body: [
            row(mixer, 'Stand mixer', state: 'open'),
            row(shoes, 'Trail shoes', state: 'taken'),
            row(camera, 'Film camera', state: 'yours'),
          ],
        );
        final wishes = await wishlist.forPlan(plan);

        expect(only().target, 'rpc/plan_wishlist');
        expect(only().body, {'target_plan_id': plan});
        expect(
          [for (final w in wishes) w.state],
          [WishState.open, WishState.taken, WishState.yours],
        );
        expect(wishes.first.wish.name, 'Stand mixer');
      },
    );

    test('a state the app doesn\'t know is the server not reached', () async {
      server.answer = (_) =>
          (status: 200, body: [row(mixer, 'Stand mixer', state: 'pledged')]);
      expect(wishlist.forPlan(plan), failsWith(WishlistProblem.unreachable));
    });

    test('claims and undoes through claim_wish and unclaim_wish', () async {
      server.answer = (_) => (status: 204, body: null);
      await wishlist.claim(plan, shoes);
      await wishlist.unclaim(plan, shoes);

      expect(
        [for (final r in server.seen) r.target],
        ['rpc/claim_wish', 'rpc/unclaim_wish'],
      );
      for (final request in server.seen) {
        expect(request.body, {'target_plan_id': plan, 'target_item_id': shoes});
      }
    });

    test('each server code becomes its problem', () async {
      for (final (code, problem) in [
        ('RD086', WishlistProblem.planNotFound),
        ('RD001', WishlistProblem.planNotFound),
        ('RD088', WishlistProblem.wishNotFound),
        ('RD089', WishlistProblem.taken),
        ('XX000', WishlistProblem.unreachable),
      ]) {
        server.answer = (_) => postgrestError(code);
        await expectLater(wishlist.claim(plan, shoes), failsWith(problem));
      }
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      expect(wishlist.forPlan(plan), failsWith(WishlistProblem.unreachable));
    });
  });
}
