import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import 'group_theme_providers.dart';

/// What the owners of one person's groups picked, by the group's id
/// (`groupThemePicksOfProvider`): what the server last said, with a tap in
/// the picker over it from the moment it is made.
///
/// [readAgain] asks again quietly: what shows stays while it does, and
/// stays when the read fails.
class GroupThemePicks extends AsyncNotifier<Map<String, GroupTheme>> {
  GroupThemePicks(this.personId);

  /// Whose groups these are.
  final String personId;

  /// The picks as the server has them.
  Map<String, GroupTheme> _saved = const {};

  /// The picks tapped here that aren't saved yet, by group.
  final _wanted = <String, GroupTheme>{};

  /// How many saves have gone through, so a read that started before one
  /// is known to be older than it.
  int _saves = 0;

  /// Whether a read runs, and whether another was asked for meanwhile: one
  /// more follows it, however many asked.
  bool _reading = false;
  bool _again = false;

  Map<String, GroupTheme> get _shown => {..._saved, ..._wanted};

  @override
  Future<Map<String, GroupTheme>> build() async {
    _reading = true;
    scheduleMicrotask(_firstRead);
    _saved = await _read();
    return _shown;
  }

  /// Once the first read has landed, or failed, reads again if a change was
  /// heard meanwhile. Not before: the first would land over the second.
  Future<void> _firstRead() async {
    if (!ref.mounted) return;
    try {
      await future;
    } on Object {
      // Shown as unknown. The next change heard asks again.
    }
    if (!ref.mounted) return;
    _reading = false;
    if (_again) unawaited(readAgain());
  }

  /// Asks the server again. A read already on its way is followed by one
  /// more, and one asked for during a save waits for it, so what lands is
  /// never older than the call, nor than a tap.
  Future<void> readAgain() async {
    if (_reading || _wanted.isNotEmpty) {
      _again = true;
      return;
    }
    _reading = true;
    try {
      do {
        _again = false;
        await _readQuietly();
      } while (_again && _wanted.isEmpty && ref.mounted);
    } finally {
      _reading = false;
    }
  }

  /// Picks [theme] for the group with [groupId]. It shows at once, and
  /// goes back to what the server has if the save fails. Gives whether it
  /// was saved.
  ///
  /// Tapped again while a save is on its way, the latest tap is what is
  /// saved after it, and the first call answers for them all.
  Future<bool> pick(String groupId, GroupTheme theme) async {
    if ((_shown[groupId] ?? GroupTheme.original) == theme) return true;
    final saving = _wanted.containsKey(groupId);
    _wanted[groupId] = theme;
    state = AsyncData(_shown);
    if (saving) return true;
    while (true) {
      final want = _wanted[groupId]!;
      final saved = await _save(groupId, want);
      if (!ref.mounted) return true;
      if (saved) {
        _saved = {..._saved, groupId: want};
        _saves++;
      }
      if (_wanted[groupId] != want) continue;
      _wanted.remove(groupId);
      state = AsyncData(_shown);
      // A save that gave up may still have reached the server.
      if (!saved || _again) unawaited(readAgain());
      return saved;
    }
  }

  Future<bool> _save(String groupId, GroupTheme theme) async {
    try {
      await ref
          .read(groupThemeRepositoryProvider)
          .set(groupId, theme)
          .timeout(LoadingTiming.giveUpAfter);
      return true;
    } on Exception {
      return false;
    }
  }

  Future<void> _readQuietly() async {
    final saves = _saves;
    try {
      final read = await _read();
      if (!ref.mounted) return;
      if (_wanted.isNotEmpty || saves != _saves) {
        _again = true;
        return;
      }
      _saved = read;
      state = AsyncData(_shown);
    } on Exception catch (error, stack) {
      if (ref.mounted && !state.hasValue) state = AsyncError(error, stack);
    }
  }

  Future<Map<String, GroupTheme>> _read() => ref
      .read(groupThemeRepositoryProvider)
      .read()
      .timeout(LoadingTiming.giveUpAfter);
}
