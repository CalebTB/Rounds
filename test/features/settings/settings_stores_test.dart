// What Sign out clears on the phone: one person's saved chats and whether
// the pay links sheet asked them, leaving everyone else's; and Help and
// contact's email, written as a mailto: link to the phone's mail app.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';
import 'package:rounds/features/chat/shared_preferences_chat_thread_copies.dart';
import 'package:rounds/features/pay_links/prefs_pay_links_ask_store.dart';
import 'package:rounds/features/settings/help_mail.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const copy = ChatThreadCopy(messages: [], reported: {}, muted: false);

  test("clearing one person's saved chats leaves the others'", () async {
    SharedPreferences.setMockInitialValues({});
    const copies = SharedPreferencesChatThreadCopies();
    await copies.keep(personId: 'p1', room: ChatRoom.event('e1'), copy: copy);
    await copies.keep(personId: 'p1', room: ChatRoom.event('e2'), copy: copy);
    await copies.keep(personId: 'p2', room: ChatRoom.event('e1'), copy: copy);

    await copies.clear('p1');
    expect(
      await copies.read(personId: 'p1', room: ChatRoom.event('e1')),
      isNull,
    );
    expect(
      await copies.read(personId: 'p1', room: ChatRoom.event('e2')),
      isNull,
    );
    expect(
      await copies.read(personId: 'p2', room: ChatRoom.event('e1')),
      isNotNull,
    );
  });

  test('forgetting the pay links ask asks that person afresh', () async {
    SharedPreferences.setMockInitialValues({});
    const store = PrefsPayLinksAskStore();
    await store.markAsked('p1');
    await store.markAsked('p2');

    await store.forget('p1');
    expect(await store.asked('p1'), isFalse);
    expect(await store.asked('p2'), isTrue);
  });

  test('Help writes a mailto: link, and says when it could not', () async {
    final launched = <Uri>[];
    final mail = UrlLauncherHelpMail(
      launch: (link) async {
        launched.add(link);
        return true;
      },
    );
    expect(await mail.write('help@rounds.test'), isTrue);
    expect(launched.single.toString(), 'mailto:help@rounds.test');

    final broken = UrlLauncherHelpMail(launch: (_) => throw Exception('no'));
    expect(await broken.write('help@rounds.test'), isFalse);
  });
}
