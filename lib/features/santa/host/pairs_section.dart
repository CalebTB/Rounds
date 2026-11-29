import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/santa_pair.dart';
import 'santa_host_people.dart';

/// Host setup's "Can't draw each other" (MvpSantaHost): a group with a row
/// for each pair, both faces and "Jordan and Dana", ended by the × that
/// removes it, then "Add a pair" behind the plus.
///
/// When the pairs make a draw impossible, [impossible] says so under the
/// group, with Motion 15 · Field error, until a pair is removed; raise
/// [impossibleCount] on each draw it stops, to shake it again.
///
/// A null [onRemove] or [onAdd] can't be tapped, while something saving
/// would conflict.
class PairsSection extends StatelessWidget {
  const PairsSection({
    super.key,
    required this.pairs,
    required this.people,
    required this.onRemove,
    required this.onAdd,
    this.impossible,
    this.impossibleCount = 0,
  });

  final List<SantaPair> pairs;
  final SantaHostPeople people;
  final ValueChanged<SantaPair>? onRemove;
  final VoidCallback? onAdd;
  final String? impossible;
  final int impossibleCount;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final remove = onRemove;
    final add = onAdd;
    return FieldFeedback(
      errorText: impossible,
      errorCount: impossibleCount,
      box: AppListGroup(
        label: strings.santaHostCantDraw,
        children: [
          for (final pair in pairs)
            _PairRow(
              names: people.pairNames(pair),
              faces: [people.faceOf(pair.a), people.faceOf(pair.b)],
              onRemove: remove == null ? null : () => remove(pair),
            ),
          // The board's Add a pair goes somewhere with no chevron: the
          // whole row is its target.
          Pressable(
            onTap: add,
            child: AppListRow(
              title: strings.santaHostAddPair,
              kind: AppListRowKind.setting,
              leading: const AppRowIcon(AppIcons.plus),
            ),
          ),
        ],
      ),
    );
  }
}

/// One pair: their two faces at `avatar-xs`, overlapping, their names,
/// and the × at the end. While [onRemove] is null the × takes no taps.
class _PairRow extends StatelessWidget {
  const _PairRow({
    required this.names,
    required this.faces,
    required this.onRemove,
  });

  final String names;
  final List<AvatarPerson> faces;
  final VoidCallback? onRemove;

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final remove = onRemove;
    return AppListRow(
      title: names,
      kind: AppListRowKind.setting,
      // The names are the row's title; the faces aren't read again.
      leading: ExcludeSemantics(
        child: AppAvatarStack(
          people: faces,
          size: AvatarSize.xs,
          semanticLabel: names,
        ),
      ),
      // While it can't be tapped the × stays, so the row keeps its shape,
      // and a tap does nothing. Its reach past its own box (AppRowClear)
      // is kept by leaving it unwrapped.
      trailing: AppRowClear(
        semanticLabel: strings.santaHostRemovePair(names),
        onTap: remove ?? _nothing,
      ),
    );
  }
}
