import 'dart:async';

import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/group_theme/group_theme_memory.dart';
import 'package:rounds/features/group_theme/group_theme_repository.dart';

/// The groups' picks in memory, as the server keeps them: none unless a
/// test gives some.
///
/// It records every read in [reads] and every save in [sets]. With
/// [readError] or [setError] set those fail; while [holdRead] or [holdSet]
/// is set they wait on it, a read having already seen what it will answer.
/// [changes] fires when it is listened to, as the real one does on joining
/// (not with [joins] false), and after each save or [pickElsewhere].
class FakeGroupThemeRepository implements GroupThemeRepository {
  FakeGroupThemeRepository([Map<String, GroupTheme>? picks])
    : picks = {...?picks};

  final Map<String, GroupTheme> picks;
  int reads = 0;
  final sets = <(String, GroupTheme)>[];
  Exception? readError;
  Exception? setError;
  Completer<void>? holdRead;
  Completer<void>? holdSet;
  bool joins = true;

  /// How many listen to [changes] now.
  int listening = 0;

  final _changes = StreamController<void>.broadcast();

  @override
  Future<Map<String, GroupTheme>> read() async {
    reads++;
    final seen = {...picks};
    await holdRead?.future;
    final failure = readError;
    if (failure != null) throw failure;
    return seen;
  }

  @override
  Future<void> set(String groupId, GroupTheme theme) async {
    sets.add((groupId, theme));
    await holdSet?.future;
    final failure = setError;
    if (failure != null) throw failure;
    pickElsewhere(groupId, theme);
  }

  /// The owner's pick lands on the server, and every phone listening hears
  /// it.
  void pickElsewhere(String groupId, GroupTheme theme) {
    picks[groupId] = theme;
    _changes.add(null);
  }

  @override
  Stream<void> changes() {
    late final StreamController<void> heard;
    StreamSubscription<void>? changes;
    heard = StreamController<void>(
      onListen: () {
        listening++;
        changes = _changes.stream.listen(heard.add);
        if (joins) heard.add(null);
      },
      onCancel: () async {
        listening--;
        await changes?.cancel();
      },
    );
    return heard.stream;
  }
}

/// The phone's copy of what each group wears, in memory. With [failure]
/// set every call throws it.
class MemoryGroupThemes implements GroupThemeMemory {
  MemoryGroupThemes([this.kept = noKeptGroupThemes]);

  KeptGroupThemes kept;
  Exception? failure;

  @override
  Future<KeptGroupThemes> read() async {
    _check();
    return kept;
  }

  @override
  Future<void> keep(String personId, Map<String, GroupTheme> themes) async {
    _check();
    kept = (personId: personId, themes: {...themes});
  }

  @override
  Future<void> forget(String personId) async {
    _check();
    if (kept.personId == personId) kept = noKeptGroupThemes;
  }

  void _check() {
    final thrown = failure;
    if (thrown != null) throw thrown;
  }
}
