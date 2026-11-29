// ErrorState.wayBack: where trying again can't help, the error state says
// so and offers the way back instead (ErrorState README).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart' show strings;
import 'harness.dart';

void main() {
  testWidgets('it has the way back in place of Try again', (tester) async {
    var back = 0;
    await pumpComponent(
      tester,
      ErrorState.wayBack(
        title: 'Couldn’t find this event',
        message: 'It may be for a group you’re not in any more.',
        backLabel: 'Back to Events',
        onBack: () => back++,
      ),
    );
    expect(find.text('Couldn’t find this event'), findsOneWidget);
    expect(find.text(strings.errorStateTryAgain), findsNothing);
    final button = tester.widget<AppButton>(find.byType(AppButton));
    expect(button.size, AppButtonSize.medium);
    expect(button.tone, AppButtonTone.secondary);
    expect(button.loadingLabel, isNull, reason: 'it never loads');

    await tester.tap(find.text('Back to Events'));
    expect(back, 1);
  });
}
