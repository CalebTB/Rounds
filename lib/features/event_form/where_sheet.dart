import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/theme/place_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../places/places_providers.dart';
import '../places/recent_place.dart';
import '../places/recent_places_list.dart';
import '../places/where_places.dart';
import 'event_form.dart';

/// Opens the Where sheet over the form (MvpCreateWhere, V2Where): "Where
/// is it?", the place's name and the address, the group's recent places,
/// and Done. The two fields are the form's own, so what is typed stays
/// however the sheet is closed: Done, its close button, the scrim or a
/// drag down.
///
/// [groupId] is the group the event is for, whose recent places it
/// offers; null for an event with no group, which has none.
///
/// Completes with true when the address's next key closed it, to go on to
/// the note, the form's next field; false otherwise.
Future<bool> showWhereSheet(
  BuildContext context,
  EventForm form, {
  String? groupId,
}) => showPlaceSheet(
  context,
  placeName: form.placeName,
  address: form.address,
  groupId: groupId,
);

/// The Where sheet over any form that has a place's name and an address,
/// such as Start a poll's (Sprint 7): the sheet edits [placeName] and
/// [address] in place, as [showWhereSheet] does the event form's.
Future<bool> showPlaceSheet(
  BuildContext context, {
  required TextEditingController placeName,
  required TextEditingController address,
  String? groupId,
}) async {
  final onward = await showAppSheet<bool>(
    context: context,
    title: AppLocalizations.of(context).eventFormWhereTitle,
    builder: (_) =>
        WhereSheet(placeName: placeName, address: address, groupId: groupId),
  );
  return onward ?? false;
}

/// The Where sheet's fields, the group's recent places and Done.
///
/// **With recent places** (V2Where) it opens on them, with no keyboard:
/// one tap on a place fills its name and address and closes the sheet
/// (V2WherePicked), and its × takes it off the list (V2WhereRemoved).
/// Tapping the place's name turns the sheet into a list (V2WhereType):
/// the address and Done fold away and the places stay under the field.
/// Once something is typed they narrow to the ones it matches, under
/// "Use" with the words typed (V2WhereMatch), which keeps them and goes
/// on to the address, as the name's next key does (V2WhereOwn). On the
/// address the places fold away and Done is back.
///
/// **With none** (V2WhereFirst), and for an event with no group, it is as
/// it was: the place's name opens with the keyboard, its next key goes to
/// the address, whose keyboard offers the phone's saved addresses (its
/// autofill hint, set 3's build notes).
///
/// The places are read as it opens (`recentPlacesProvider`). The keyboard
/// waits for them, `PlaceAmounts.keyboardWaits` at most, so it doesn't
/// rise only to make way for the list. Once a field is tapped or a place
/// removed, the list holds still.
///
/// The board's footnote under the address, "Friends tap the address to
/// open it in their maps app.", waits for directions (decision 12).
class WhereSheet extends ConsumerStatefulWidget {
  const WhereSheet({
    super.key,
    required this.placeName,
    required this.address,
    this.groupId,
  });

  final TextEditingController placeName;
  final TextEditingController address;

  /// The group whose recent places it offers, or null for none.
  final String? groupId;

  @override
  ConsumerState<WhereSheet> createState() => _WhereSheetState();
}

class _WhereSheetState extends ConsumerState<WhereSheet> {
  final _nameFocus = FocusNode();
  final _addressFocus = FocusNode();
  RecentPlacesList? _places;
  Timer? _keyboardWaits;

  /// Whether there have been places to list since the sheet opened. They
  /// only arrive before a field is tapped (the list holds still after),
  /// so nothing with the keyboard is ever rebuilt by this turning true.
  bool _listed = false;

  /// True from "Use" or the name's next key until the address has the
  /// keyboard: the address is back in the sheet to take it.
  bool _goingToAddress = false;

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(_focusChanged);
    _addressFocus.addListener(_focusChanged);
    widget.placeName.addListener(_typed);
    final groupId = widget.groupId;
    if (groupId == null) return;
    final places = _places = RecentPlacesList(
      memory: ref.read(placesMemoryProvider),
      clock: ref.read(clockProvider),
      personId: ref.read(currentPersonProvider)?.id,
      groupId: groupId,
    )..addListener(_placesChanged);
    _keyboardWaits = Timer(PlaceAmounts.keyboardWaits, _openOnTheName);
    ref.listenManual(recentPlacesProvider(groupId), (_, read) {
      final found = read.value;
      if (found == null) return;
      final first = !places.isRead;
      places.take(found);
      if (first && found.isEmpty) _openOnTheName();
      if (first) _keyboardWaits?.cancel();
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _keyboardWaits?.cancel();
    widget.placeName.removeListener(_typed);
    _places?.dispose();
    _nameFocus.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  /// With no places to open on, the keyboard goes to the place's name, as
  /// it always did, unless the person is already somewhere.
  void _openOnTheName() {
    _keyboardWaits?.cancel();
    if (!mounted || _nameFocus.hasFocus || _addressFocus.hasFocus) return;
    _nameFocus.requestFocus();
  }

  void _focusChanged() {
    if (_nameFocus.hasFocus || _addressFocus.hasFocus) {
      _keyboardWaits?.cancel();
      _places?.hold();
    }
    if (_addressFocus.hasFocus) _goingToAddress = false;
    setState(() {});
  }

  void _typed() => setState(() {});

  void _placesChanged() => setState(() {});

  /// [child] ready to fold away while the sheet is a list. A sheet that
  /// has had no places to list never folds, so [child] is drawn as it
  /// always was, to the pixel (MvpCreateWhere's golden).
  Widget _folding({required bool open, required Widget child}) =>
      _listed ? Unfold(open: open, child: child) : child;

  /// Keeps the words typed and goes on to the address (V2WhereOwn).
  void _toAddress() {
    setState(() => _goingToAddress = true);
    // The address may be folded away: it takes the keyboard once it is
    // back in the sheet.
    _addressFocus.requestFocus();
  }

  /// One tap on a place: its name and address, and back to the event.
  void _pick(RecentPlace place) {
    widget.placeName.text = place.name ?? '';
    widget.address.text = place.address ?? '';
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(eventLimitsProvider).value;
    final places = _places;
    final any = places != null && places.shown.isNotEmpty;
    if (any) _listed = true;
    // The sheet as a list: the name has the keyboard and there are places
    // to show under it.
    final asList = any && _nameFocus.hasFocus && !_goingToAddress;
    final showsPlaces =
        places != null &&
        (any || places.canUndo) &&
        !_addressFocus.hasFocus &&
        !_goingToAddress;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextField(
            label: strings.eventFormPlaceNameLabel,
            controller: widget.placeName,
            focusNode: _nameFocus,
            autofocus: places == null,
            textInputAction: TextInputAction.next,
            // "Jordan's place", as the boards write it: only the first
            // letter. The address takes a capital on each word.
            textCapitalization: TextCapitalization.sentences,
            maxLength: limits?.placeName,
            valueMovesLayout: false,
            onEditingComplete: _toAddress,
          ),
          _folding(
            open: !asList,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space3),
              child: AppTextField(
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
            ),
          ),
          if (places != null)
            Unfold(
              open: showsPlaces,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: WherePlaces(
                  list: places,
                  typed: asList ? widget.placeName.text.trim() : '',
                  onUseOwn: _toAddress,
                  onPick: _pick,
                ),
              ),
            ),
          _folding(
            open: !asList,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space4),
              child: AppButton(
                label: strings.eventFormWhereDone,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
