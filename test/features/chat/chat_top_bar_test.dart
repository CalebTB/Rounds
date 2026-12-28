// The crew chat's top bar with its glass (V2SearchFromChat, search-1 Part
// C): the glass, the bell and back keep their full size at every text
// size, before the group's name is read and after, and a long name is cut
// rather than push them out.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_top_bar.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/app_harness.dart';

void main() {
  Future<void> pumpBar(
    WidgetTester tester, {
    required Phone phone,
    required double scale,
    required String? subtitle,
  }) async {
    usePhone(tester, phone);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Column(
            children: [
              ChatTopBar(
                back: strings.tabCrew,
                title: strings.crewChatTitle,
                subtitle: subtitle,
                muted: false,
                onBack: () {},
                onMute: () {},
                glass: AppIconButton(
                  icon: AppIcons.search,
                  semanticLabel: strings.searchGlass,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      for (final subtitle in [
        null,
        'The Usuals',
        'The friends who still go to the lake every single summer',
      ]) {
        testWidgets('${phone.size.width.round()} wide at ${scale}x, under it '
            '${subtitle ?? 'nothing yet'}', (tester) async {
          await pumpBar(tester, phone: phone, scale: scale, subtitle: subtitle);
          expect(tester.takeException(), isNull);
          for (final label in [
            strings.topBarBack(strings.tabCrew),
            strings.searchGlass,
            strings.chatMute,
          ]) {
            final at = tester.getRect(find.bySemanticsLabel(label));
            expect(at.width, greaterThanOrEqualTo(AppSizes.tapMin));
            expect(at.left, greaterThanOrEqualTo(0));
            expect(at.right, lessThanOrEqualTo(phone.size.width));
          }
        });
      }
    }
  }
}
