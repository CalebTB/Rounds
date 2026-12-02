// What the message menu's tests share: a chat in memory with Sam signed
// in, one of Jordan's messages and one of Sam's own, each a plain bubble
// wrapped in the menu as the thread wraps it, in a scrolling list inside a
// toast host. Not the chat screen: its thread is tested on its own.
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTextSelectionToolbarButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_message_menu.dart';
import 'package:rounds/features/chat/chat_providers.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/app_harness.dart' show Phone, usePhone, everydayPhone;
import '../../support/fake_chat_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// The English strings. Not `app_harness.dart`'s, which brings in the
/// whole app and its router.
final AppLocalizations strings = lookupAppLocalizations(const Locale('en'));

const eventId = 'friendsgiving';

/// Jordan's message and Sam's, as MvpChatMenu and MvpChatMenuOwn have
/// them.
const friendsWords = 'anyone doing green beans?';
const ownWords = 'I can. Pick you up at 4:30.';

/// A long message, for the sizes tests.
const longWords =
    'Can anyone give me a ride from the east side? I will be leaving '
    'work late and the buses stop running at nine on a holiday.';

/// The chat, the bubbles and what the menu told the thread.
class MenuWorld {
  MenuWorld({String friendsBody = friendsWords, String ownBody = ownWords})
    : chat = FakeChatRepository(callerId: sam.id) {
    friends = chat.addText(eventId, authorId: jordan.id, body: friendsBody);
    own = chat.addText(eventId, authorId: sam.id, body: ownBody);
  }

  final FakeChatRepository chat;
  late final ChatMessage friends;
  late final ChatMessage own;

  /// The messages the menu said were deleted, and reported.
  final deleted = <String>[];
  final reported = <String>[];

  /// Pumps the two bubbles on [platform]'s look, on [phone] at
  /// [textScale].
  Future<void> pump(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.iOS,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    usePhone(tester, phone);
    Widget bubble(ChatMessage message, {required bool own}) => Align(
      alignment: own
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ChatMessageMenu(
        message: message,
        own: own,
        senderName: own ? sam.firstName : jordan.firstName,
        onDeleted: () => deleted.add(message.id),
        onReported: () => reported.add(message.id),
        child: PlainBubble(message.body, key: ValueKey(message.id)),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [chatRepositoryProvider.overrideWithValue(chat)],
        child: MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
          builder: (context, page) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: page!,
          ),
          home: Scaffold(
            body: ToastHost(
              // Every bubble built, wherever the list is scrolled to.
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.space4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Room above the first bubble for its menu.
                    const SizedBox(height: AppSizes.tapMin * 3),
                    bubble(friends, own: false),
                    const SizedBox(height: AppSizes.tapMin * 3),
                    bubble(own, own: true),
                    // Room to scroll.
                    const SizedBox(height: AppSizes.tapMin * 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// A plain bubble: the message's words with a little room round them.
class PlainBubble extends StatelessWidget {
  const PlainBubble(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: ChatMessageMenu.isShownOf(context)
          ? context.colors.fill
          : context.colors.surface,
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.space3),
      child: Text(words),
    ),
  );
}

/// The bubble showing [words].
Finder bubbleOf(String words) => find.text(words);

/// The phone's own menu.
Finder get phoneMenu => find.byType(AdaptiveTextSelectionToolbar);

/// [label] in the phone's own menu.
Finder menuItem(String label) =>
    find.descendant(of: phoneMenu, matching: find.text(label));

/// Opens the menu on [words]' bubble with a tap.
Future<void> openMenu(WidgetTester tester, String words) async {
  await tester.tap(bubbleOf(words));
  await tester.pumpAndSettle();
}

/// Brings [label] into view in the phone's own menu. At a large text size
/// the phone's menu holds fewer choices: iPhone's pages through them with
/// its arrows, Android's puts the rest under its overflow button. This
/// steps on with the phone's own control until [label] shows, as a friend
/// would.
Future<void> showInMenu(WidgetTester tester, String label) async {
  for (var step = 0; step < 4 && menuItem(label).evaluate().isEmpty; step++) {
    final material = find.descendant(
      of: phoneMenu,
      matching: find.byType(IconButton),
    );
    if (material.evaluate().isNotEmpty) {
      await tester.tap(material.last);
    } else {
      // iPhone's next arrow: the rightmost arrow showing. The back arrow
      // is laid out on the first page too, but not shown.
      final arrows = find
          .descendant(
            of: phoneMenu,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is CupertinoTextSelectionToolbarButton &&
                  widget.text == null &&
                  widget.buttonItem == null,
            ),
          )
          .hitTestable();
      final next = arrows.evaluate().reduce(
        (a, b) =>
            tester.getCenter(find.byElementPredicate((e) => e == a)).dx >
                tester.getCenter(find.byElementPredicate((e) => e == b)).dx
            ? a
            : b,
      );
      await tester.tap(find.byElementPredicate((e) => e == next));
    }
    await tester.pumpAndSettle();
  }
  expect(menuItem(label), findsOneWidget);
}

/// The button labelled [label] in the open sheet.
Finder sheetButton(String label) => find.widgetWithText(AppButton, label).first;

/// What reached the phone's clipboard.
class PhoneClipboard {
  PhoneClipboard(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final copied = <String>[];
}
