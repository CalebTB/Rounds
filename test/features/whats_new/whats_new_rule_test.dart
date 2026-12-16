import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/installed_version.dart';
import 'package:rounds/features/whats_new/seen/prefs_whats_new_seen_store.dart';
import 'package:rounds/features/whats_new/seen/whats_new_rule.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen.dart';
import 'package:rounds/features/whats_new/seen/whats_new_seen_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When What's new is due (whats-new-1, Builds 1, 2 and 4; Done when 1 to
/// 3 and 6, the rule's side). Each row of the deep dive's "When it shows
/// and when it doesn't" table that the rule decides is a test here; the
/// rows the start decides (a push, a link, the background, setup) are in
/// `whats_new_start_test.dart`.
void main() {
  final v150 = AppVersion.tryParse('1.5.0');
  final v160 = AppVersion.tryParse('1.6.0');
  final v161 = AppVersion.tryParse('1.6.1');
  final v170 = AppVersion.tryParse('1.7.0');

  WhatsNewStart start({
    bool firstOpen = false,
    AppVersion? installed,
    String? seen,
    String? cards = '1.6.0',
  }) => whatsNewStart(
    firstOpen: firstOpen,
    installed: installed,
    seen: seen,
    cardsVersion: cards,
  );

  group('the rule', () {
    test('an update from 1.5, nothing remembered yet, is due once', () {
      expect(start(installed: v160), const WhatsNewStart(due: true));
    });

    test('an update from a release whose preview was shown is due', () {
      expect(start(installed: v160, seen: '1.5.0').due, isTrue);
    });

    test('a new install is never due, and remembers its own version', () {
      expect(
        start(firstOpen: true, installed: v160),
        const WhatsNewStart(due: false, record: '1.6.0'),
      );
      // Even with cards for another version, or none.
      expect(
        start(firstOpen: true, installed: v161, cards: null),
        const WhatsNewStart(due: false, record: '1.6.1'),
      );
    });

    test('once seen, the same version is never due again', () {
      expect(start(installed: v160, seen: '1.6.0'), WhatsNewStart.nothing);
    });

    test('a new build of the same version shows nothing new: the build '
        'number never counts', () {
      // `InstalledVersion` reads the version name without its build.
      expect(AppVersion.tryParse('1.6.0+42'), v160);
      expect(start(installed: v160, seen: '1.6.0').due, isFalse);
    });

    test('a fixes-only update is due, with its own cards', () {
      expect(start(installed: v161, seen: '1.6.0', cards: '1.6.1').due, isTrue);
    });

    test('someone who skipped versions is due once, for the newest only', () {
      expect(start(installed: v170, seen: '1.5.0', cards: '1.7.0').due, isTrue);
      expect(
        start(installed: v170, seen: '1.7.0', cards: '1.7.0').due,
        isFalse,
      );
    });

    test('never due without cards for exactly the installed version', () {
      expect(start(installed: v160, cards: null), WhatsNewStart.nothing);
      expect(start(installed: v161, cards: '1.6.0'), WhatsNewStart.nothing);
      expect(start(installed: v150, cards: '1.6.0'), WhatsNewStart.nothing);
    });

    test('a version remembered from later, as after a downgrade, is not '
        'due', () {
      expect(start(installed: v160, seen: '1.7.0').due, isFalse);
    });

    test('a remembered value that is not a version counts as nothing '
        'remembered', () {
      expect(start(installed: v160, seen: 'nonsense').due, isTrue);
    });

    test('an installed version that cannot be read is never due', () {
      expect(start(installed: null), WhatsNewStart.nothing);
      expect(start(firstOpen: true, installed: null), WhatsNewStart.nothing);
    });
  });

  group('at start', () {
    Future<WhatsNewSeen> atStart({
      bool firstOpen = false,
      String installed = '1.6.0',
      required WhatsNewSeenStore store,
      String? cards = '1.6.0',
    }) => readWhatsNewAtStart(
      firstOpen: firstOpen,
      installed: _Installed(installed),
      store: store,
      cardsVersion: cards,
    );

    test('a new install writes its version as seen, and the next open of '
        'the same version is not due', () async {
      final store = MemoryWhatsNewSeenStore();
      expect((await atStart(firstOpen: true, store: store)).due, isFalse);
      expect(store.version, '1.6.0');
      expect((await atStart(store: store)).due, isFalse);
    });

    test('an update is due until marked, and marking remembers the version '
        'and ends it for this open', () async {
      final store = MemoryWhatsNewSeenStore('1.5.0');
      final seen = await atStart(store: store);
      expect(seen.due, isTrue);
      seen.mark('1.6.0');
      expect(seen.due, isFalse);
      await pumpEventQueue();
      expect(store.version, '1.6.0');
      expect((await atStart(store: store)).due, isFalse);
    });

    test('when the memory cannot be read, nothing is due this open', () async {
      final seen = await atStart(store: _Broken());
      expect(seen.due, isFalse);
    });

    test(
      'a memory that cannot be written still ends it for this open',
      () async {
        final seen = await atStart(store: _Broken(readable: true));
        expect(seen.due, isTrue);
        seen.mark('1.6.0');
        expect(seen.due, isFalse);
        await pumpEventQueue();
      },
    );
  });

  test('the phone keeps it under whats_new_seen, beside launch_seen', () async {
    SharedPreferences.setMockInitialValues({'launch_seen': true});
    const store = PrefsWhatsNewSeenStore();
    expect(await store.read(), isNull);
    await store.write('1.6.0');
    expect(await store.read(), '1.6.0');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('whats_new_seen'), '1.6.0');
  });
}

class _Installed implements InstalledVersion {
  _Installed(this.version);

  final String version;

  @override
  Future<AppVersion?> read() async => AppVersion.tryParse(version);
}

class _Broken implements WhatsNewSeenStore {
  _Broken({this.readable = false});

  final bool readable;

  @override
  Future<String?> read() async {
    if (readable) return null;
    throw StateError('no preferences');
  }

  @override
  Future<void> write(String version) async => throw StateError('read-only');
}
