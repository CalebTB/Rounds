import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../store/plus_store_providers.dart';

/// The yellow line in the three sheets someone who pays for Rounds+ can
/// walk away through (V2PlusLeave, V2PlusDelete, V2PlusDeleteAccount):
/// "Apple keeps charging you" in `callout-strong` over [detail] in
/// `footnote`, both `sunny-ink` on `sunny-tint` with `radius-md`, and a
/// small `surface` Open Apple at the end, under the words once it would
/// crowd them (`TextAndEnd`). It asks nothing: the sheet's red button works
/// as before.
///
/// With a null [detail] there is nothing to say and it takes no room, so a
/// sheet looks as it always did. The answer can come a moment after the
/// sheet: the line then opens over the buttons (`Unfold`), which don't move,
/// and folds away the same if renewal is turned off meanwhile.
///
/// It keeps its own `space-4` to the buttons under it.
///
/// Open Apple shows only where the phone has the store (`PlusStore.canBuy`):
/// Android can't open Apple's subscriptions, as its pass page has no Manage.
class AppleChargingLine extends ConsumerStatefulWidget {
  const AppleChargingLine({super.key, required this.detail});

  final String? detail;

  @override
  ConsumerState<AppleChargingLine> createState() => _AppleChargingLineState();
}

class _AppleChargingLineState extends ConsumerState<AppleChargingLine> {
  /// What it said last, kept while it folds away.
  late String _said = widget.detail ?? '';

  @override
  void didUpdateWidget(AppleChargingLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    _said = widget.detail ?? _said;
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(plusStoreProvider);
    return Unfold(
      open: widget.detail != null,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space4),
        child: _Line(
          detail: _said,
          onOpenApple: store.canBuy ? () => unawaited(store.manage()) : null,
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.detail, required this.onOpenApple});

  final String detail;

  /// Null leaves the button out.
  final VoidCallback? onOpenApple;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final open = onOpenApple;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.plusLeavingTitle,
          style: AppTextStyles.calloutStrong.copyWith(color: c.sunnyInk),
        ),
        Text(detail, style: AppTextStyles.footnote.copyWith(color: c.sunnyInk)),
      ],
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.sunnyTint,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.space4,
            AppSpacing.space3,
            AppSpacing.space3,
            AppSpacing.space3,
          ),
          child: open == null
              ? words
              : TextAndEnd(
                  text: words,
                  end: AppButton(
                    label: strings.plusLeavingOpen,
                    size: AppButtonSize.small,
                    tone: AppButtonTone.surface,
                    onPressed: open,
                  ),
                ),
        ),
      ),
    );
  }
}
