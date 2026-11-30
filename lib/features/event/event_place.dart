import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/maps/maps_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'open_address.dart';

/// Where, on the event page (MvpEvent): the place's name in `callout` over
/// its address in `footnote` and `text-muted`, and Directions at the end
/// in `callout-strong`.
///
/// With an address, tapping the words or Directions opens the maps
/// chooser (`openAddress`): the words show the place, Directions asks for
/// directions there. A long press on the words copies the address, on
/// either phone: Android's own chooser has no Copy address of its own, so
/// this is where it is there. Without an address there is nothing to tap
/// and no Directions ("No address means nothing to tap").
///
/// When Directions no longer fits beside the words, at a large text size
/// on a small phone, it goes under them, at their start (`TextAndEnd`).
class EventPlace extends ConsumerWidget {
  const EventPlace({super.key, this.placeName, this.address});

  final String? placeName;
  final String? address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final place = placeName;
    final callout = AppTextStyles.callout.copyWith(color: c.text);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (place != null) Text(place, style: callout),
        if (address case final address?)
          Text(
            address,
            // On its own it is the line's main words.
            style: place == null
                ? callout
                : AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    final to = address;
    // The place and its address read as one line of words.
    if (to == null) return MergeSemantics(child: words);

    void open({required bool directions}) => unawaited(
      openAddress(
        context,
        maps: ref.read(mapsOpenerProvider),
        address: to,
        directions: directions,
      ),
    );
    void copy() => unawaited(
      copyAddress(to, toasts: ToastHost.maybeOf(context), strings: strings),
    );

    return TextAndEnd(
      endMaxShare: null,
      topAligned: true,
      text: Semantics(
        hint: strings.eventAddressHint,
        onLongPressHint: strings.eventMapsCopyAddress,
        onLongPress: copy,
        child: GestureDetector(
          onLongPress: copy,
          child: Pressable(
            onTap: () => open(directions: false),
            child: MergeSemantics(child: words),
          ),
        ),
      ),
      end: Pressable(
        onTap: () => open(directions: true),
        child: Semantics(
          hint: strings.eventAddressHint,
          // A `tap-min` target, its words at the top, level with the
          // place's name.
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.tapMin,
              minHeight: AppSizes.tapMin,
            ),
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                strings.eventDirections,
                style: AppTextStyles.calloutStrong.copyWith(color: c.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
