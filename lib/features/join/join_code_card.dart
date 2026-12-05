import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'join_choice_card.dart';
import 'join_or_start_controller.dart';
import 'join_or_start_form.dart';

/// The "Join a group" card: the invite code field, and under it why a code
/// didn't work (MvpGroupBadCode), shaking once each time (Motion 15).
///
/// The QR button and the invite link wait ("Not yet"), so the field takes
/// the card's width and the note is the approved "Type the code a friend
/// sent you." The code is taken in any case, with spaces or hyphens: the
/// server reads past them. Its keyboard key joins, through [onSubmit].
class JoinCodeCard extends ConsumerStatefulWidget {
  const JoinCodeCard({super.key, required this.onSubmit});

  final VoidCallback onSubmit;

  /// The key that joins: Join on iPhone. Android's keyboards have no Join
  /// key, and Flutter refuses to open the keyboard there for one, so Go.
  /// Chosen by the phone, not the theme, since it is the phone's keyboard.
  static TextInputAction get joinKey =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? TextInputAction.join
      : TextInputAction.go;

  @override
  ConsumerState<JoinCodeCard> createState() => _JoinCodeCardState();
}

class _JoinCodeCardState extends ConsumerState<JoinCodeCard> {
  /// Starts with the form's code: an invite link opened on this phone fills
  /// it in (decision 16).
  late final _code = TextEditingController(
    text: ref.read(joinOrStartProvider).code,
  );

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final problem = ref.watch(joinOrStartProvider.select((f) => f.codeProblem));
    final tries = ref.watch(joinOrStartProvider.select((f) => f.codeTries));
    return JoinChoiceCard(
      title: strings.joinCardTitle,
      note: strings.joinCardNote,
      field: AppTextField(
        label: strings.joinCodeLabel,
        controller: _code,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: JoinCodeCard.joinKey,
        errorText: problem == null ? null : _say(strings, problem),
        errorCount: tries,
        onChanged: ref.read(joinOrStartProvider.notifier).codeChanged,
        onSubmitted: (_) => widget.onSubmit(),
      ),
    );
  }

  static String _say(AppLocalizations strings, CodeProblem problem) =>
      switch (problem) {
        CodeProblem.notFound => strings.joinCodeNotFound,
        CodeProblem.expired => strings.joinCodeExpired,
        CodeProblem.alreadyInGroup => strings.joinAlreadyInGroup,
        CodeProblem.noProfile => strings.joinNoProfile,
        CodeProblem.tooManyTries => strings.joinCodeTooManyTries,
      };
}
