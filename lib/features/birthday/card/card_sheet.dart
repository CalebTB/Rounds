import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../notes/birthday_note_tile.dart';

/// The card's notes, on a `bg` sheet with `radius-xl` top corners, padded
/// `space-5` above and `space-4` at the sides (V2BdayCardOpen): every note
/// as a tilted note (`BirthdayNoteTile`), oldest first, in two columns
/// `space-3` apart, the older half down the left and the rest down the
/// right, which starts `space-6` lower. A screen reader hears it as
/// "Messages", the notes in that order (Builds 23).
///
/// At the end (V2BdayCardThanks), `space-5` under the notes and at the
/// sheet's foot when they don't fill it: "That's everyone. The card stays
/// on your profile." in `footnote`, `text-muted`, and, when [onThanks] is
/// given, Say thanks in crew chat, a `button-lg` in plum with the speech
/// bubble, `space-3` under it.
///
/// Motion 49 moves it through [sheet], which slides it up from below, and
/// [note], which lands each note, rising `space-4` as it fades in.
class CardSheet extends StatelessWidget {
  const CardSheet({
    super.key,
    required this.card,
    this.onThanks,
    this.scrolls = true,
    this.sheet = 1,
    this.note = _landed,
  });

  final BirthdayCard card;
  final VoidCallback? onThanks;

  /// False when the card around it scrolls whole, at the largest text
  /// sizes: the sheet is then as tall as what it holds.
  final bool scrolls;
  final double sheet;

  /// How far the note at an index, oldest first, has landed.
  final double Function(int index) note;

  static double _landed(int index) => 1;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final foot = math.max(
      MediaQuery.paddingOf(context).bottom,
      AppSpacing.space4,
    );
    final notes = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space4,
        AppSpacing.space5,
        AppSpacing.space4,
        0,
      ),
      child: _Columns(notes: card.notes, note: note),
    );
    final end = Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space4,
        AppSpacing.space5,
        AppSpacing.space4,
        foot,
      ),
      child: _End(onThanks: onThanks),
    );
    final Widget body = scrolls
        ? CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: notes),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(alignment: Alignment.bottomCenter, child: end),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [notes, end],
          );
    return FractionalTranslation(
      translation: Offset(0, 1 - sheet),
      child: Semantics(
        container: true,
        label: strings.birthdayCardMessages,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.radiusXl),
            ),
          ),
          child: body,
        ),
      ),
    );
  }
}

/// The notes in two columns, the older half on the left.
class _Columns extends StatelessWidget {
  const _Columns({required this.notes, required this.note});

  final List<BirthdayNote> notes;
  final double Function(int index) note;

  @override
  Widget build(BuildContext context) {
    final left = (notes.length + 1) ~/ 2;
    Widget column(int from, int to) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space3,
      children: [
        for (var i = from; i < to; i++)
          _Landing(
            shown: note(i),
            child: BirthdayNoteTile(note: notes[i]),
          ),
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space3,
      children: [
        Expanded(child: column(0, left)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: BirthdayAmounts.notesStagger),
            child: column(left, notes.length),
          ),
        ),
      ],
    );
  }
}

/// A note landing: up from `space-4` below as it fades in.
class _Landing extends StatelessWidget {
  const _Landing({required this.shown, required this.child});

  final double shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: shown,
    child: Transform.translate(
      offset: Offset(0, (1 - shown) * BirthdayAmounts.noteRise),
      child: child,
    ),
  );
}

/// The footer line, and Say thanks when there is one.
class _End extends StatelessWidget {
  const _End({required this.onThanks});

  final VoidCallback? onThanks;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final thanks = onThanks;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space3,
      children: [
        Text(
          strings.birthdayCardEnd,
          textAlign: TextAlign.center,
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
        if (thanks != null)
          AppButton(
            label: strings.birthdayCardSayThanks,
            icon: AppIcons.chatSay,
            onPressed: thanks,
          ),
      ],
    );
  }
}
