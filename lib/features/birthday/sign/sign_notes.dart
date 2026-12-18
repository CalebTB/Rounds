import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../notes/birthday_note_tile.dart';
import 'note_landing.dart';

/// Everyone's notes so far as tilted notes in two columns, `space-3`
/// apart (V2BdayCard, V2BdayCardSigned), oldest first, across then down:
/// the first on the left, the second on the right, and so on. Your own
/// reads "You" under your words, with your face.
///
/// With [landMine] your note lands as it first appears (Motion 34).
class SignNotes extends StatelessWidget {
  const SignNotes({
    super.key,
    required this.notes,
    required this.myId,
    this.landMine = false,
  });

  final List<BirthdayNote> notes;
  final String? myId;
  final bool landMine;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    Widget tile(BirthdayNote note) {
      final mine = note.authorId == myId;
      return NoteLanding(
        key: ValueKey(note.authorId),
        lands: mine && landMine,
        child: BirthdayNoteTile(
          note: note,
          shownName: mine ? strings.birthdaySignYou : null,
        ),
      );
    }

    Widget column(int side) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space3,
        children: [for (var i = side; i < notes.length; i += 2) tile(notes[i])],
      ),
    );

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.space3,
        children: [column(0), column(1)],
      ),
    );
  }
}
