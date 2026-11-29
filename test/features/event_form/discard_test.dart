// Decision 22: Cancel, and Android's back, ask before throwing away what
// was typed on Create or changed on Edit: "Discard this event?" (Edit:
// "Discard your changes?"), a danger Discard over a ghost Keep editing.
// With nothing typed or changed the form closes at once.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import 'event_form_support.dart';

/// The two ways out of the form.
enum Way { cancel, back }

/// Cancel or Android's back. Unless [settle], only a few frames pass, for
/// a form that is still sending: its loader never settles.
Future<void> leave(WidgetTester tester, Way way, {bool settle = true}) async {
  switch (way) {
    case Way.cancel:
      await tester.tap(topBarText(strings.topBarCancel));
    case Way.back:
      await tester.binding.handlePopRoute();
  }
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(AppDurations.durationBase);
  }
}

Finder get discardButton =>
    find.widgetWithText(AppButton, strings.eventFormDiscard);
Finder get keepEditing => find.text(strings.eventFormKeepEditing);

void main() {
  for (final way in Way.values) {
    group('Create, by ${way.name}', () {
      testWidgets('with nothing typed it closes at once', (tester) async {
        final world = FormWorld();
        await world.pump(tester);
        await openCreate(tester, tab: AppRoutes.events);
        await leave(tester, way);
        expect(find.text(strings.eventFormDiscardTitle), findsNothing);
        expect(createScreen, findsNothing);
        expect(locationOf(tester), AppRoutes.events);
      });

      testWidgets('with something typed it asks; Keep editing keeps it all, '
          'Discard closes it sending nothing', (tester) async {
        final world = FormWorld();
        await world.pump(tester);
        await openCreate(tester, tab: AppRoutes.events);
        await type(tester, nameField, 'Friendsgiving');
        await leave(tester, way);
        expect(find.text(strings.eventFormDiscardTitle), findsOneWidget);
        // The confirm's line in the sheet's body, `space-4` over its
        // buttons (MvpEditCancel, the sign-out sheet).
        final note = find.text(strings.eventFormDiscardNote);
        final line = tester.widget<Text>(note);
        expect(line.style!.fontSize, AppTextStyles.callout.fontSize);
        expect(line.style!.color, AppColors.light.textMuted);
        expect(
          tester.getRect(discardButton).top - tester.getRect(note).bottom,
          AppSpacing.space4,
        );
        final button = tester.widget<AppButton>(discardButton);
        expect(button.tone, AppButtonTone.danger);
        // Discard over Keep editing.
        expect(
          tester.getRect(discardButton).bottom,
          lessThanOrEqualTo(tester.getRect(keepEditing).top),
        );

        await tester.tap(keepEditing);
        await tester.pumpAndSettle();
        expect(find.text(strings.eventFormDiscardTitle), findsNothing);
        expect(createScreen, findsOneWidget);
        expect(textIn(tester, nameField), 'Friendsgiving');

        await leave(tester, way);
        await tester.tap(discardButton);
        await tester.pumpAndSettle();
        expect(createScreen, findsNothing);
        expect(locationOf(tester), AppRoutes.events);
        expect(world.events.created, isEmpty);
      });

      testWidgets('while it sends, it does nothing; the event is sent and '
          'its page opens', (tester) async {
        final world = FormWorld();
        await world.pump(tester);
        await openCreate(tester);
        await type(tester, nameField, 'Friendsgiving');
        await pickDayOnAndroid(tester, 30);
        final hold = world.events.hold = Completer<void>();
        await tester.ensureVisible(mainButton);
        await tester.tap(mainButton);
        await tester.pump();
        await leave(tester, way, settle: false);
        expect(find.text(strings.eventFormDiscardTitle), findsNothing);
        expect(createScreen, findsOneWidget);
        world.events.hold = null;
        hold.complete();
        await tester.pumpAndSettle();
        expect(world.events.created, hasLength(1));
        expect(createScreen, findsNothing);
        expect(
          locationOf(tester),
          AppRoutes.eventOn(
            AppRoutes.home,
            world.events.created.single.eventId,
          ),
        );
      });

      testWidgets('a picked day alone counts as something to lose', (
        tester,
      ) async {
        final world = FormWorld();
        await world.pump(tester);
        await openCreate(tester);
        await pickDayOnAndroid(tester, 30);
        await leave(tester, way);
        expect(find.text(strings.eventFormDiscardTitle), findsOneWidget);
      });
    });

    group('Edit, by ${way.name}', () {
      testWidgets('while it saves, it does nothing; the change is saved and '
          'the form closes', (tester) async {
        final world = FormWorld();
        final id = world.addSamsEvent();
        await world.pump(tester);
        await openEdit(tester, id);
        await type(tester, nameField, 'Friendsgiving!');
        final hold = world.events.hold = Completer<void>();
        await tester.ensureVisible(mainButton);
        await tester.tap(mainButton);
        await tester.pump();
        await leave(tester, way, settle: false);
        expect(find.text(strings.eventFormDiscardChangesTitle), findsNothing);
        expect(editScreen, findsOneWidget);
        world.events.hold = null;
        hold.complete();
        await tester.pumpAndSettle();
        expect(world.events.updated, hasLength(1));
        expect(world.events.eventWith(id)!.title, 'Friendsgiving!');
        expect(editScreen, findsNothing);
      });

      testWidgets('with nothing changed it closes at once', (tester) async {
        final world = FormWorld();
        final id = world.addSamsEvent();
        await world.pump(tester);
        await openEdit(tester, id);
        await leave(tester, way);
        expect(find.text(strings.eventFormDiscardChangesTitle), findsNothing);
        expect(editScreen, findsNothing);
        expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
      });

      testWidgets('with a change it asks; Keep editing keeps it, Discard '
          'closes it saving nothing', (tester) async {
        final world = FormWorld();
        final id = world.addSamsEvent();
        await world.pump(tester);
        await openEdit(tester, id);
        await tapShown(tester, santaSwitch);
        await leave(tester, way);
        expect(find.text(strings.eventFormDiscardChangesTitle), findsOneWidget);
        expect(find.text(strings.eventFormDiscardChangesNote), findsOneWidget);

        await tester.tap(keepEditing);
        await tester.pumpAndSettle();
        expect(editScreen, findsOneWidget);
        expect(tester.widget<AppSwitch>(santaSwitch).value, isTrue);

        await leave(tester, way);
        await tester.tap(discardButton);
        await tester.pumpAndSettle();
        expect(editScreen, findsNothing);
        expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.events, id));
        expect(world.events.updated, isEmpty);
        expect(world.events.eventWith(id)!.secretSanta, isFalse);
      });
    });
  }

  testWidgets('Save changes closes the form without asking', (tester) async {
    final world = FormWorld();
    final id = world.addSamsEvent();
    await world.pump(tester);
    await openEdit(tester, id);
    await type(tester, nameField, 'Friendsgiving!');
    await tapShown(tester, mainButton);
    expect(find.text(strings.eventFormDiscardChangesTitle), findsNothing);
    expect(editScreen, findsNothing);
  });
}
