import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/list_row/list_group_position.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photo_reads.dart';
import '../data/photos_pass.dart';
import 'album_route.dart';
import 'album_words.dart';

/// The album's row in Group settings (V2AlbumManage), over Mute this
/// group, for the owner and a member alike: "Album" in `body`, "85 photos
/// from 4 events" under it in `footnote`, and a chevron. It opens the
/// album over Group settings, back coming here again (Motion 56). With
/// nothing in the album yet it reads "No photos yet", and the album opens
/// on its empty state (V2AlbumEmpty).
///
/// It is there for a group that has Rounds+ (`photosPassProvider`), and
/// once that has ended for as long as there are photos: a group without
/// it gets no row for an album nobody can add to (hidden-1). It reads the
/// pass and the album itself, and opens under the rows above once both
/// are in (`UnfoldingRow`).
///
/// [then] is the row under it when the album's row would be its group's
/// first, as on a member's Group settings: a group's first row has no
/// hairline over it, so [then] is drawn as the first while the album's
/// row isn't there.
class AlbumManageRow extends ConsumerWidget {
  const AlbumManageRow({super.key, required this.groupId, this.then});

  final String groupId;
  final Widget? then;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final pass = ref.watch(photosPassProvider(groupId)).value;
    final album = ref.watch(photoAlbumProvider(groupId)).value;
    final shows =
        album != null &&
        pass != null &&
        (pass.state == PhotosPassState.on || album.events.isNotEmpty);
    final row = UnfoldingRow(
      open: shows,
      row: album == null
          ? const SizedBox.shrink()
          : AppListRow(
              title: strings.photosAlbumTitle,
              subtitle: strings.albumCounts(album),
              kind: AppListRowKind.setting,
              onTap: () => unawaited(
                openAlbum(context, groupId, from: AlbumFrom.settings),
              ),
            ),
    );
    final next = then;
    if (next == null) return row;
    final first = ListGroupPosition.isFirstOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListGroupPosition(isFirst: first, child: row),
        ListGroupPosition(isFirst: first && !shows, child: next),
      ],
    );
  }
}
