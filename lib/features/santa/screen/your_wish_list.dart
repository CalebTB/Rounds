import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/wish_list.dart';
import '../state/santa_controller.dart';
import 'add_link_sheet.dart';
import 'wish_draft.dart';
import 'wish_link_opening.dart';

/// Your wish list (MvpSantaIn): the note, "Things you'd like", then the
/// link tiles two per row with "Add a link" at the end of the same grid,
/// and the line saying who sees it. Optional, and editable before and
/// after the draw.
///
/// It saves as you write (`WishDraft`): the note after a pause and when
/// you leave it, a tile as soon as it is added or removed. A save that
/// fails says so in a problem toast, with Retry; what you wrote stays.
/// "Add a link" opens the Add a link sheet (MvpSantaInEdit); a tile opens
/// its link in the browser, and its cross removes it. A link pasted into
/// the note moves down into a tile.
///
/// [saved] is the list as the screen first read it; later reads don't
/// replace what is being written.
class YourWishList extends ConsumerStatefulWidget {
  const YourWishList({super.key, required this.eventId, required this.saved});

  final String eventId;
  final WishList saved;

  @override
  ConsumerState<YourWishList> createState() => _YourWishListState();
}

class _YourWishListState extends ConsumerState<YourWishList> {
  late final WishDraft _draft;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final container = ProviderScope.containerOf(context, listen: false);
    final eventId = widget.eventId;
    _draft = WishDraft(
      saved: widget.saved,
      save: (wish) => container
          .read(santaControllerProvider(eventId).notifier)
          .saveWish(wish),
      limits: () => container.read(santaLimitsProvider).value,
    );
    _focus.addListener(() {
      if (!_focus.hasFocus) unawaited(_draft.saveNow());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final toasts = ToastHost.maybeOf(context);
    final strings = AppLocalizations.of(context);
    _draft.onFailed = (_) => toasts?.show(
      AppToastMessage.problem(
        strings.santaWishSaveFailed,
        onRetry: () => unawaited(_draft.saveNow()),
      ),
    );
  }

  @override
  void dispose() {
    _focus.dispose();
    _draft.dispose();
    super.dispose();
  }

  Future<void> _addLink() async {
    final link = await showAddLinkSheet(context, hasLink: _draft.hasLink);
    if (link != null) _draft.addLink(link);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(santaLimitsProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        AppTextField(
          label: strings.santaWishNoteLabel,
          controller: _draft.note,
          focusNode: _focus,
          note: true,
          textCapitalization: TextCapitalization.sentences,
          maxLength: limits?.note,
          onChanged: _draft.noteChanged,
        ),
        ListenableBuilder(
          listenable: _draft,
          builder: (context, _) => AppTileGrid(
            semanticLabel: strings.santaWishLinks,
            tiles: [
              for (final link in _draft.links)
                AppLinkTile(
                  key: ValueKey(link.url),
                  link: link.uri,
                  name: link.name,
                  onTap: () => unawaited(openWishLink(context, ref, link.uri)),
                  onRemove: () => _draft.removeLink(link),
                ),
              if (_draft.canAddLink)
                AppAddTile(
                  label: strings.santaAddLinkTile,
                  onTap: () => unawaited(_addLink()),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: Text(
            strings.santaWishFootnote,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
  }
}
