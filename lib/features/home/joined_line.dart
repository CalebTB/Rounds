import '../../l10n/generated/app_localizations.dart';

/// Step 1's line once friends are in (MvpHomeNewJoined): everyone in
/// [names], in the order they joined, "Priya, Sam and Jordan are in." Past
/// three it names the first three and counts the rest.
String joinedLine(AppLocalizations strings, List<String> names) =>
    switch (names) {
      [] => throw ArgumentError.value(names, 'names', 'nobody has joined'),
      [final only] => strings.homeNewJoinedOne(only),
      [final first, final second] => strings.homeNewJoinedTwo(first, second),
      [final first, final second, final third] => strings.homeNewJoinedThree(
        first,
        second,
        third,
      ),
      [final first, final second, final third, ...final rest] =>
        strings.homeNewJoinedMore(first, second, third, rest.length),
    };
