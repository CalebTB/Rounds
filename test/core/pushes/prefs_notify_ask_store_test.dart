// Whether Allow notifications was answered, kept on the phone through
// shared_preferences (Sprint 6, decision 5).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/prefs_notify_ask_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a phone that never answered has not been asked', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await const PrefsNotifyAskStore().asked(), isFalse);
  });

  test('once answered it stays answered, under its one key', () async {
    SharedPreferences.setMockInitialValues({});
    const store = PrefsNotifyAskStore();
    await store.markAsked();
    expect(await store.asked(), isTrue);
    expect(await const PrefsNotifyAskStore().asked(), isTrue);

    final kept = await SharedPreferences.getInstance();
    expect(kept.getBool(PrefsNotifyAskStore.askedKey), isTrue);
  });

  test('an answer kept from an earlier run is read back', () async {
    SharedPreferences.setMockInitialValues({
      PrefsNotifyAskStore.askedKey: true,
    });
    expect(await const PrefsNotifyAskStore().asked(), isTrue);
  });
}
