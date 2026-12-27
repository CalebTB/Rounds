// The event chat's photo cards on the smallest and largest phones, up to
// the largest text (photos-2, Part A; build rule 3): nothing clipped, both
// buttons whole.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../../../support/app_harness.dart';
import '../../../support/reachable.dart';
import '../../../support/real_font.dart';
import 'photo_ask_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';
      for (final (name, card, count) in <(String, ChatPhotoCard, int)>[
        ('the ask', lastNight, 0),
        ('the count', lastNight, 6),
        ('the last call', clearsSoon, 41),
      ]) {
        testWidgets('$name $where', (tester) async {
          await askWorld(
            card: card,
            photos: askPhotos(count, [riley, alex]),
          ).open(tester, askId, phone: phone, textScale: scale);
          expect(tester.takeException(), isNull);
          await expectReachable(tester, addPhotos, whole: true);
          if (count > 0) {
            await expectReachable(tester, seeAll, whole: true);
            // Side by side they are the same size; one under the other,
            // as wide as each other.
            final (add, all) = (
              tester.getRect(addPhotos),
              tester.getRect(seeAll),
            );
            expect(all.width, moreOrLessEquals(add.width));
            if (all.left != add.left) {
              expect(all.top, add.top);
              expect(all.height, add.height);
            }
          }
        });
      }
    }
  }
}
