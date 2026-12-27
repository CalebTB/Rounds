import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/photos_pass.dart';
import '../locked/photos_lapsed_line.dart';

/// The top of the album (V2Album, V2AlbumEmpty, V2AlbumLapsed): "Album" in
/// `large-title`, `space-1` in and down; under it [subtitle] in `callout`
/// and `text-muted`, the group's name and what the album holds, with
/// `space-3` below; and, once the group's Rounds+ has ended, the line that
/// says so (`PhotosLapsedLine`, photos-1 Part E), `space-3` over what
/// comes next.
///
/// The title is one word on one line: at the largest text on a small phone
/// it shrinks to fit rather than break. The subtitle wraps.
class AlbumTitle extends StatelessWidget {
  const AlbumTitle({
    super.key,
    required this.groupId,
    required this.subtitle,
    this.pass,
  });

  final String groupId;

  /// Null while there is nothing to say yet: the line is left out.
  final String? subtitle;

  /// The group's Rounds+, once known.
  final PhotosPass? pass;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = subtitle;
    final pass = this.pass;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space1,
            AppSpacing.space1,
            0,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  AppLocalizations.of(context).photosAlbumTitle,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTextStyles.largeTitle.copyWith(color: c.text),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            0,
            AppSpacing.space1,
            AppSpacing.space3,
          ),
          child: line == null
              ? null
              : WidestWordFits(
                  child: Text(
                    line,
                    style: AppTextStyles.callout.copyWith(color: c.textMuted),
                  ),
                ),
        ),
        if (pass != null && pass.state == PhotosPassState.lapsed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: PhotosLapsedLine(groupId: groupId, endedAt: pass.endedAt),
          ),
      ],
    );
  }
}
