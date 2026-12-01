// The owner's camera badge on the group mark (MvpManage, MvpManagePhoto)
// and the Leave group row's icon in both views (MvpManage,
// MvpManageMember): where each sits, its colours, and that the badge is
// decoration on the mark's button.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/manage/manage_camera_badge.dart';
import 'package:rounds/features/manage/manage_off_row.dart';
import 'package:rounds/features/manage/manage_row_icon.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import 'manage_test_kit.dart';

/// The badge on Group settings.
Finder badge() => onManage(find.byType(ManageCameraBadge));

/// The one icon inside [row].
AppIcon iconIn(WidgetTester tester, Finder row) => tester.widget<AppIcon>(
  find.descendant(of: row, matching: find.byType(AppIcon)),
);

void main() {
  group('the camera badge', () {
    testWidgets('the owner\'s mark wears it: chip-md, coral with the camera '
        'in on-coral, space-1 past the mark\'s bottom corner', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(badge(), findsOneWidget);
      final c = tester.element(badge()).colors;
      final circle = tester.widget<DecoratedBox>(
        find.descendant(of: badge(), matching: find.byType(DecoratedBox)),
      );
      final look = circle.decoration as BoxDecoration;
      expect(look.color, c.coral);
      expect(look.shape, BoxShape.circle);
      expect(look.boxShadow!.single.color, c.bg);
      final camera = iconIn(tester, badge());
      expect(camera.icon, AppIcons.camera);
      expect(camera.color, c.onCoral);

      final mark = tester.getRect(onManage(find.byType(GroupLetterTile)));
      final at = tester.getRect(badge());
      expect(at.size, const Size.square(AppSizes.chipMd));
      expect(at.right, mark.right + AppSpacing.space1);
      expect(at.bottom, mark.bottom + AppSpacing.space1);
    });

    testWidgets('it is decoration: the mark is still the one button, heard '
        'as Add a group photo, and tapping the badge opens the photo sheet', (
      tester,
    ) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      expect(
        onManage(find.bySemanticsLabel(strings.manageAddPhotoLabel)),
        findsWidgets,
      );
      expect(
        onManage(find.bySemanticsLabel(strings.manageChangePhotoLabel)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: badge(),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.label != null,
          ),
        ),
        findsNothing,
      );
      await tapAndSettle(tester, badge());
      expect(find.text(strings.managePhotoChoose), findsOneWidget);
    });

    testWidgets('a member\'s mark has none', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openManage(tester);

      expect(badge(), findsNothing);
    });
  });

  group('the Leave group icon', () {
    testWidgets('the owner\'s turned-off Leave leads with it in text-subtle; '
        'Transfer has none', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
      await openManage(tester);

      final leave = onManage(
        find.widgetWithText(ManageOffRow, strings.manageLeave),
      );
      final c = tester.element(leave).colors;
      final icon = iconIn(tester, leave);
      expect(icon.icon, AppIcons.leave);
      expect(icon.color, c.textSubtle);
      expect(
        tester.getSize(
          find.descendant(of: leave, matching: find.byType(ManageRowIcon)),
        ),
        const Size.square(AppSizes.avatarSm),
      );
      expect(
        find.descendant(
          of: manageRow(strings.manageTransfer),
          matching: find.byType(ManageRowIcon),
        ),
        findsNothing,
      );
    });

    testWidgets('a member\'s Leave leads with it, the icon and the words in '
        'danger', (tester) async {
      await pumpApp(tester, auth: FakeAuth.signedInAs(jordan));
      await openManage(tester);

      final c = tester.element(leaveRow()).colors;
      final icon = iconIn(tester, leaveRow());
      expect(icon.icon, AppIcons.leave);
      expect(icon.color, c.danger);
      final words = tester.widget<Text>(
        find.descendant(
          of: leaveRow(),
          matching: find.text(strings.manageLeave),
        ),
      );
      expect(words.style!.color, c.danger);
      // The words start after the icon tile, as a row with an avatar's do.
      expect(
        tester.getTopLeft(find.text(strings.manageLeave)).dx,
        greaterThan(tester.getRect(find.byType(ManageRowIcon)).right),
      );
    });
  });
}
