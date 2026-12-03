import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/santa_pair.dart';
import 'santa_host_people.dart';

/// Add a pair (MvpSantaPair): a sheet, "Who can't draw each other?" over
/// "Tap two people, like a couple.", with a person tile for each of
/// [inIds], two per row, the host as "You" with their own initial in the
/// face.
///
/// Two can be picked. A third tap picks that person in place of the first
/// one picked, as a tile that is picked fills while the old one empties
/// (Motion 19 · Tile pick); tapping a picked tile empties it. With two
/// picked, "Dana and Jordan won't draw each other." shows under the tiles,
/// or, for a pair in [taken], that they already can't. "Add this pair"
/// waits for two who aren't a pair yet.
///
/// Completes with the pair to add, or null for any way out of the sheet.
Future<SantaPair?> pickPair(
  BuildContext context, {
  required List<String> inIds,
  required Set<SantaPair> taken,
  required SantaHostPeople people,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<SantaPair>(
    context: context,
    title: strings.santaHostPairTitle,
    subtitle: strings.santaHostPairNote,
    builder: (_) =>
        PairPicker(inIds: people.youFirst(inIds), taken: taken, people: people),
  );
}

/// The sheet's tiles, its line and its button.
class PairPicker extends StatefulWidget {
  const PairPicker({
    super.key,
    required this.inIds,
    required this.taken,
    required this.people,
  });

  final List<String> inIds;
  final Set<SantaPair> taken;
  final SantaHostPeople people;

  @override
  State<PairPicker> createState() => _PairPickerState();
}

class _PairPickerState extends State<PairPicker> {
  /// Who is picked, in the order they were.
  final _picked = <String>[];

  void _tap(String id) {
    setState(() {
      if (_picked.remove(id)) return;
      if (_picked.length == 2) _picked.removeAt(0);
      _picked.add(id);
    });
  }

  SantaPair? get _pair =>
      _picked.length == 2 ? SantaPair(_picked[0], _picked[1]) : null;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final people = widget.people;
    final pair = _pair;
    final taken = pair != null && widget.taken.contains(pair);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        AppTileGrid(
          semanticLabel: strings.santaHostPairPeople,
          tiles: [
            for (final id in widget.inIds)
              AppPersonTile(
                name: people.nameOf(id),
                // "You" on the host's tile, their own initial in its face.
                faceName: people.faceOf(id).name,
                color: people.faceOf(id).color,
                personId: id,
                picked: _picked.contains(id),
                onTap: () => _tap(id),
              ),
          ],
        ),
        if (pair != null) _PairLine(pair: pair, taken: taken, people: people),
        AppButton(
          label: strings.santaHostAddThisPair,
          onPressed: pair == null || taken
              ? null
              : () => Navigator.of(context).pop(pair),
        ),
      ],
    );
  }
}

/// "**Dana and Jordan** won't draw each other.", the names in
/// `callout-strong` and `text`, the rest in `callout` and `text-muted`,
/// read out as it changes.
class _PairLine extends StatelessWidget {
  const _PairLine({
    required this.pair,
    required this.taken,
    required this.people,
  });

  final SantaPair pair;
  final bool taken;
  final SantaHostPeople people;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final names = people.pairNames(pair);
    final line = taken
        ? strings.santaHostPairAlready(names)
        : strings.santaHostPairWontDraw(names);
    final at = line.indexOf(names);
    final muted = AppTextStyles.callout.copyWith(color: c.textMuted);
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        at < 0
            ? TextSpan(text: line)
            : TextSpan(
                children: [
                  TextSpan(text: line.substring(0, at)),
                  TextSpan(
                    text: names,
                    style: AppTextStyles.calloutStrong.copyWith(color: c.text),
                  ),
                  TextSpan(text: line.substring(at + names.length)),
                ],
              ),
        style: muted,
      ),
    );
  }
}
