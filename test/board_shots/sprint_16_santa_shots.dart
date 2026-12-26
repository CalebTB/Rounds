// Sprint 16.6 · Secret Santa on the event page: once you've said you're
// going, the RSVP card asks whether you're in the swap too. Alex, with
// five going and two maybe, and everyone else in the swap.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';

import '../features/event/event_test_kit.dart' show openEvent;
import '../features/santa/screen/santa_screen_kit.dart';
import '../support/fake_event_photos.dart';
import 'board_shot.dart';

final sprint16SantaShots = [
  BoardShot(
    board: 'MvpSantaEventAsk',
    dark: 'DarkSantaEventAsk',
    open: (tester) async {
      final alex = testPeople[2];
      final world = SantaWorld(alex)
        ..santa.budgetCents = 3000
        ..answers({
          for (final p in testPeople)
            if (p != alex) p: SantaAnswer.joined,
        });
      for (final (i, person) in testPeople.indexed) {
        world.event.events.putAnswer(
          world.eventId,
          person.id,
          i < 5 ? RsvpResponse.going : RsvpResponse.maybe,
        );
      }
      await world.pump(tester, eventPhotos: FakeEventPhotos.free());
      await openEvent(tester, world.eventId);
    },
  ),
];
