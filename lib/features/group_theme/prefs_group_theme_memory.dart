import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/theme.dart';
import 'group_theme_memory.dart';

/// [GroupThemeMemory] through `shared_preferences`: iPhone's user defaults,
/// Android's shared preferences. One key, holding the person and their
/// groups' themes together, so it is only ever one person's.
class PrefsGroupThemeMemory implements GroupThemeMemory {
  const PrefsGroupThemeMemory();

  /// The one key, under the app's own preferences.
  static const key = 'group_themes';

  static const _person = 'person';
  static const _themes = 'themes';

  @override
  Future<KeptGroupThemes> read() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(key);
    if (text == null) return noKeptGroupThemes;
    try {
      final kept = jsonDecode(text) as Map<String, dynamic>;
      final themes = kept[_themes] as Map<String, dynamic>;
      return (
        personId: kept[_person] as String,
        themes: {
          for (final MapEntry(key: groupId, value: theme) in themes.entries)
            groupId: GroupTheme.named(theme as String?),
        },
      );
    } on Object {
      // A copy this version can't read is no copy.
      return noKeptGroupThemes;
    }
  }

  @override
  Future<void> keep(String personId, Map<String, GroupTheme> themes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode({
        _person: personId,
        _themes: {
          for (final MapEntry(key: groupId, value: theme) in themes.entries)
            groupId: theme.name,
        },
      }),
    );
  }

  @override
  Future<void> forget(String personId) async {
    if ((await read()).personId != personId) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
