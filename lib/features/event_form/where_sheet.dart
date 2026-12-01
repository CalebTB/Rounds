import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'event_form.dart';

/// Opens the Where sheet over the form (MvpCreateWhere): "Where is it?",
/// the place's name and the address, and Done. The two fields are the
/// form's own, so what is typed stays however the sheet is closed: Done,
/// its close button, the scrim or a drag down.
///
/// Completes with true when the address's next key closed it, to go on to
/// the note, the form's next field; false otherwise.
Future<bool> showWhereSheet(BuildContext context, EventForm form) =>
    showPlaceSheet(context, placeName: form.placeName, address: form.address);

/// The Where sheet over any form that has a place's name and an address,
/// such as Start a poll's (Sprint 7): the sheet edits [placeName] and
/// [address] in place, as [showWhereSheet] does the event form's.
Future<bool> showPlaceSheet(
  BuildContext context, {
  required TextEditingController placeName,
  required TextEditingController address,
}) async {
  final onward = await showAppSheet<bool>(
    context: context,
    title: AppLocalizations.of(context).eventFormWhereTitle,
    builder: (_) => WhereSheet(placeName: placeName, address: address),
  );
  return onward ?? false;
}

/// The Where sheet's fields and Done. The place's name opens with the
/// keyboard; its next key goes to the address, whose keyboard offers the
/// phone's saved addresses (its autofill hint, set 3's build notes).
///
/// The board's footnote under the address, "Friends tap the address to
/// open it in their maps app.", waits for directions (decision 12).
class WhereSheet extends ConsumerStatefulWidget {
  const WhereSheet({super.key, required this.placeName, required this.address});

  final TextEditingController placeName;
  final TextEditingController address;

  @override
  ConsumerState<WhereSheet> createState() => _WhereSheetState();
}

class _WhereSheetState extends ConsumerState<WhereSheet> {
  final _addressFocus = FocusNode();

  @override
  void dispose() {
    _addressFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(eventLimitsProvider).value;
    return AutofillGroup(
      child: Column(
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
                label: strings.eventFormPlaceNameLabel,
                controller: widget.placeName,
                autofocus: true,
                textInputAction: TextInputAction.next,
                // "Jordan's place", as the boards write it: only the first
                // letter. The address takes a capital on each word.
                textCapitalization: TextCapitalization.sentences,
                maxLength: limits?.placeName,
                valueMovesLayout: false,
                onEditingComplete: _addressFocus.requestFocus,
              ),
              AppTextField(
                label: strings.eventFormAddressLabel,
                controller: widget.address,
                focusNode: _addressFocus,
                keyboardType: TextInputType.streetAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.fullStreetAddress],
                textCapitalization: TextCapitalization.words,
                maxLength: limits?.address,
                valueMovesLayout: false,
                onEditingComplete: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
          AppButton(
            label: strings.eventFormWhereDone,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
