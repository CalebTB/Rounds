import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/limits_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/wish_list.dart';
import '../models/wish_text.dart';

/// Opens the Add a link sheet over the Secret Santa screen
/// (MvpSantaInEdit) and completes with the link to add as a tile, or null
/// when it was closed. [hasLink] says whether a link is already a tile.
Future<WishLink?> showAddLinkSheet(
  BuildContext context, {
  required bool Function(String url) hasLink,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<WishLink>(
    context: context,
    title: strings.santaAddLinkTitle,
    subtitle: strings.santaAddLinkSubtitle,
    builder: (_) => AddLinkSheet(hasLink: hasLink),
  );
}

/// The Add a link sheet's fields and button (MvpSantaInEdit): Link, which
/// opens with the keyboard, then the optional "What is it?" with its note,
/// and Add link. Add link checks the link (`checkLink`) and says what is
/// wrong under it; nothing is fetched from the site.
class AddLinkSheet extends ConsumerStatefulWidget {
  const AddLinkSheet({super.key, required this.hasLink});

  final bool Function(String url) hasLink;

  @override
  ConsumerState<AddLinkSheet> createState() => _AddLinkSheetState();
}

class _AddLinkSheetState extends ConsumerState<AddLinkSheet> {
  final _link = TextEditingController();
  final _name = TextEditingController();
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

  void _add() {
    final strings = AppLocalizations.of(context);
    final limits = ref.read(santaLimitsProvider).value;
    final check = checkLink(_link.text, maxLength: limits?.linkUrl);
    if (check case GoodLink(:final url) when !widget.hasLink(url)) {
      Navigator.of(
        context,
      ).pop(WishLink(url: url, name: tidyLinkName(_name.text)));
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
              autofocus: true,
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
              onSubmitted: (_) => _add(),
            ),
          ],
        ),
        AppButton(label: strings.santaAddLinkButton, onPressed: _add),
      ],
    );
  }
}
