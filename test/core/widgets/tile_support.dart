import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/widgets/widgets.dart';

/// The people on the tiles, as on MvpSantaPair.
const tilePeople = ['You', 'Dana', 'Jordan', 'Marcus', 'Priya'];

/// A screen that owns which people are picked, as Add a pair does.
class PeopleHost extends StatefulWidget {
  const PeopleHost({
    super.key,
    this.start = const {},
    this.exclusive = false,
    this.card = false,
  });

  final Set<String> start;
  final bool exclusive;

  /// New circle's white cards (V2CircleNew).
  final bool card;

  @override
  State<PeopleHost> createState() => PeopleHostState();
}

class PeopleHostState extends State<PeopleHost> {
  late final Set<String> picked = {...widget.start};

  @override
  Widget build(BuildContext context) => AppTileGrid(
    semanticLabel: 'People who are in',
    exclusive: widget.exclusive,
    tiles: [
      for (final (i, name) in tilePeople.indexed)
        AppPersonTile(
          name: name,
          color: AvatarColor.forJoinOrder(i),
          picked: picked.contains(name),
          exclusive: widget.exclusive,
          card: widget.card,
          onTap: () => setState(() {
            if (widget.exclusive) picked.clear();
            if (!picked.remove(name)) picked.add(name);
          }),
        ),
    ],
  );
}

Finder tileOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(AppPersonTile));
