import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// A few photos in a card or under a heading, all laid out at once
/// (V2Album, V2ChatPhotoCount, V2PhotosLocked): [columns] in a row,
/// `space-1` apart. It takes the width it is given and doesn't scroll.
///
/// A page of an event's photos is a [SliverPhotoGrid] instead.
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.tiles,
    this.columns = PhotoAmounts.columns,
  });

  final List<Widget> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) => GridView.count(
    crossAxisCount: columns,
    mainAxisSpacing: AppSpacing.space1,
    crossAxisSpacing: AppSpacing.space1,
    shrinkWrap: true,
    primary: false,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    children: tiles,
  );
}

/// A whole page of photos inside a scroll view, edge to edge and nearly
/// touching (V2PhotosAll, V2CollagePick). Only the tiles near the screen
/// are made, so an event's 300 scroll as easily as 3. Give the tiles a
/// `radius` of 0.
///
/// Give each tile a key and [indexOfKey] its place now, and a tile keeps
/// its picture when photos land above it.
class SliverPhotoGrid extends StatelessWidget {
  const SliverPhotoGrid({
    super.key,
    required this.count,
    required this.tile,
    this.indexOfKey,
    this.columns = PhotoAmounts.columns,
  });

  final int count;
  final Widget Function(BuildContext context, int index) tile;
  final int? Function(Key key)? indexOfKey;
  final int columns;

  @override
  Widget build(BuildContext context) => SliverGrid.builder(
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisSpacing: PhotoAmounts.pageGap,
      crossAxisSpacing: PhotoAmounts.pageGap,
    ),
    itemCount: count,
    findChildIndexCallback: indexOfKey,
    itemBuilder: tile,
  );
}
