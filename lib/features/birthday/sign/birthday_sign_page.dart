import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/connectivity/connectivity_providers.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../birthday_models.dart';
import '../birthday_repository.dart';
import 'sign_button.dart';
import 'sign_controller.dart';
import 'sign_crossfade.dart';
import 'sign_notes.dart';
import 'sign_providers.dart';
import 'sign_words.dart';
import 'signed_row.dart';

/// Sign the group card (V2BdayCard), and once you have, signed
/// (V2BdayCardSigned), for [plan] with its [notes] so far.
///
/// "Sign Priya's card" and when she opens it; your message, up to
/// `birthday_note_max_length` characters; "Signed so far · 4" over
/// everyone's notes; Sign the card pinned under them. Signing plays
/// Motion 34: the field gives way to "You signed" with Edit, the button to
/// Signed, the count to "5 of 7", and your note lands among the others.
/// Signed, "Still to sign" names who is left ([stillToSign]).
///
/// Edit brings the field back with your note, until the card goes out
/// ([now] past `sendsAt`); a note can't be emptied once signed. A friend
/// who hasn't signed may still add one on the day (a late note).
class BirthdaySignPage extends ConsumerStatefulWidget {
  const BirthdaySignPage({
    super.key,
    required this.plan,
    required this.notes,
    required this.stillToSign,
    required this.now,
  });

  final BirthdayPlan plan;
  final List<BirthdayNote> notes;

  /// Who in the group hasn't signed, in name order; null until the group
  /// is read.
  final List<String>? stillToSign;

  final DateTime now;

  @override
  ConsumerState<BirthdaySignPage> createState() => _BirthdaySignPageState();
}

class _BirthdaySignPageState extends ConsumerState<BirthdaySignPage> {
  final _words = TextEditingController();
  final _focus = FocusNode();

  /// Where the toasts rise from: inside the content, so they sit above the
  /// pinned button (`PinnedActionBody`).
  final _content = GlobalKey();

  /// The field is back over a signed note.
  bool _editing = false;

  /// Your first note is on its way, and lands when it first shows.
  bool _landMine = false;

  @override
  void initState() {
    super.initState();
    _words.addListener(_typed);
  }

  @override
  void dispose() {
    _words
      ..removeListener(_typed)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  void _typed() => setState(() {});

  BirthdayPlan get _plan => widget.plan;

  /// Past the moment the card goes out: a signed note can't change.
  bool get _out => !widget.now.isBefore(_plan.sendsAt);

  void _edit() {
    setState(() {
      _editing = true;
      _words.text = _plan.yourNote ?? '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  Future<void> _send() async {
    final first = !_plan.youSigned;
    FocusManager.instance.primaryFocus?.unfocus();
    if (first) setState(() => _landMine = true);
    final failure = await ref
        .read(signProvider(_plan.id).notifier)
        .sign(_plan, _words.text);
    if (!mounted) return;
    if (failure == null) {
      setState(() => _editing = false);
      return;
    }
    setState(() => _landMine = false);
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(_content.currentContext ?? context);
    switch (failure.problem) {
      case BirthdayProblem.sent:
        setState(() => _editing = false);
        toasts?.show(AppToastMessage.confirm(strings.birthdaySignTooLate));
      case BirthdayProblem.unreachable || BirthdayProblem.refused:
        toasts?.show(
          AppToastMessage.problem(
            strings.birthdaySignFailed,
            onRetry: () {
              if (mounted) unawaited(_send());
            },
          ),
        );
      case BirthdayProblem.notFound:
        // The plan is read again and the screen says it isn't open.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final sign = ref.watch(signProvider(_plan.id));
    final online = ref.watch(isOnlineProvider).value ?? true;
    final maxLength = ref.watch(birthdayNoteMaxLengthProvider).value;
    final myId = ref.watch(currentPersonProvider.select((p) => p?.id));
    final writing = !_plan.youSigned || _editing;
    final typed = _words.text.trim();
    final changed = !_editing || typed != _plan.yourNote;
    final face = sign.sending
        ? SignButtonFace.sending
        : writing
        ? SignButtonFace.sign
        : sign.landed
        ? SignButtonFace.signed
        : SignButtonFace.none;
    final day = _plan.birthday.toDateTime();
    final notes = widget.notes;
    final left = widget.stillToSign;

    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      contentTop: 0,
      content: Column(
        key: _content,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space1,
              children: [
                Semantics(
                  header: true,
                  child: OneWordFits(
                    strings.birthdaySignTitle(_plan.personName),
                    style: AppTextStyles.title1.copyWith(color: c.text),
                  ),
                ),
                Text(
                  strings.birthdaySignOpensOn(_plan.personName, day),
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ),
          SignCrossfade(
            child: writing
                ? AppTextField(
                    key: const ValueKey(#field),
                    label: strings.birthdaySignField,
                    controller: _words,
                    focusNode: _focus,
                    note: true,
                    maxLength: maxLength,
                    textCapitalization: TextCapitalization.sentences,
                  )
                : SignedRow(
                    key: const ValueKey(#signed),
                    line: _out
                        ? strings.birthdaySignWentOut
                        : strings.birthdaySignChangeUntil(day),
                    onEdit: _out ? null : _edit,
                  ),
          ),
          if (notes.isNotEmpty) ...[
            SignCrossfade(
              delay: AppDurations.durationFast,
              child: _Overline(
                _plan.youSigned
                    ? strings.birthdaySignedSoFar(
                        _plan.signedCount,
                        _plan.groupSize,
                      )
                    : strings.birthdaySignSoFar(_plan.signedCount),
              ),
            ),
            SignNotes(notes: notes, myId: myId, landMine: _landMine),
          ],
          if (_plan.youSigned && left != null && left.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space1,
                AppSpacing.space4,
                AppSpacing.space1,
                0,
              ),
              child: Text(
                strings.stillToSign(
                  left,
                  reminded: !widget.now.isBefore(
                    _plan.sendsAt.subtract(const Duration(days: 1)),
                  ),
                ),
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ),
        ],
      ),
      action: SignButton(
        face: face,
        onSign: typed.isNotEmpty && changed && online ? _send : null,
      ),
    );
  }
}

/// The heading over the notes: "SIGNED SO FAR · 5 OF 7" in `overline`,
/// capitals, `text-muted`, `space-5` above and `space-2` below, `space-1`
/// in from the sides (V2BdayCard).
class _Overline extends StatelessWidget {
  _Overline(this.text) : super(key: ValueKey(text));

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space5,
        AppSpacing.space1,
        AppSpacing.space2,
      ),
      child: Semantics(
        header: true,
        child: OneWordFits(
          text.toUpperCase(),
          style: AppTextStyles.overline.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      ),
    );
  }
}
