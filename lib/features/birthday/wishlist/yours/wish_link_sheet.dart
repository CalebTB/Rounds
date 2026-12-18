import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/limits_providers.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../santa/models/wish_text.dart';
import '../data/wishlist_repository.dart';

/// A link for your wishlist, as the sheet gives it back: its link, checked
/// and with `https://` in front when it was typed without, and its name,
/// tidied, or null so the tile shows the site.
typedef WishLinkAnswer = ({String url, String? name});

/// Opens the sheet that adds a link to your wishlist, or with [wish],
/// changes that one, over the screen and the tab bar, and completes with
/// the link to save, or null when it was closed. [hasLink] says whether a
/// link is already on the list; [wish]'s own link doesn't count.
///
/// It is Secret Santa's Add a link sheet (MvpSantaInEdit; bday-2 Decided
/// 2): Link, which opens with the keyboard, then the optional "What is
/// it?" with its note, and the button; changing a link opens with both
/// filled in.
Future<WishLinkAnswer?> showWishLinkSheet(
  BuildContext context, {
  required bool Function(String url) hasLink,
  Wish? wish,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<WishLinkAnswer>(
    context: context,
    title: wish == null
        ? strings.wishlistAddTitle
        : strings.wishlistChangeTitle,
    subtitle: wish == null ? strings.wishlistAddSubtitle : null,
    builder: (_) => WishLinkSheet(
      wish: wish,
      hasLink: (url) => url != wish?.url && hasLink(url),
    ),
  );
}

/// The wishlist link sheet's fields and button. Its button checks the link
/// (`checkLink`, as Secret Santa's does, with `wish_link_url_max_length`)
/// and says what is wrong under it; nothing is fetched from the site.
class WishLinkSheet extends ConsumerStatefulWidget {
  const WishLinkSheet({super.key, required this.hasLink, this.wish});

  final bool Function(String url) hasLink;

  /// The link being changed, or null when adding one.
  final Wish? wish;

  @override
  ConsumerState<WishLinkSheet> createState() => _WishLinkSheetState();
}

class _WishLinkSheetState extends ConsumerState<WishLinkSheet> {
  late final _link = TextEditingController(text: widget.wish?.url);
  late final _name = TextEditingController(text: widget.wish?.name);
  final _nameFocus = FocusNode();
  String? _error;
  int _tries = 0;

  @override
  void dispose() {
    _link.dispose();
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _done() {
    final strings = AppLocalizations.of(context);
    final limits = ref.read(santaLimitsProvider).value;
    final check = checkLink(_link.text, maxLength: limits?.linkUrl);
    if (check case GoodLink(:final url) when !widget.hasLink(url)) {
      Navigator.of(
        context,
      ).pop<WishLinkAnswer>((url: url, name: tidyLinkName(_name.text)));
      return;
    }
    final error = switch (check) {
      GoodLink() => strings.santaLinkAlready,
      BadLink(problem: LinkProblem.empty) => strings.santaLinkEmpty,
      BadLink(problem: LinkProblem.notALink) => strings.santaLinkNotALink,
      BadLink(problem: LinkProblem.tooLong) => strings.santaLinkTooLong,
    };
    setState(() {
      _error = error;
      _tries++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(santaLimitsProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space3,
          children: [
            AppTextField(
              label: strings.santaLinkLabel,
              controller: _link,
              autofocus: widget.wish == null,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              valueMovesLayout: false,
              errorText: _error,
              errorCount: _tries,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onEditingComplete: _nameFocus.requestFocus,
            ),
            AppTextField(
              label: strings.santaLinkNameLabel,
              controller: _name,
              focusNode: _nameFocus,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              maxLength: limits?.linkName,
              valueMovesLayout: false,
              helperText: strings.santaLinkNameHelper,
              onSubmitted: (_) => _done(),
            ),
          ],
        ),
        AppButton(
          label: widget.wish == null
              ? strings.wishlistAddButton
              : strings.wishlistChangeButton,
          onPressed: _done,
        ),
      ],
    );
  }
}
