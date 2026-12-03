import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/pushes/device_registration.dart';
import '../../core/pushes/push_permission.dart';
import '../../core/pushes/push_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'push_turn_on.dart';

/// Settings' banner while the phone has pushes off for Rounds
/// (MvpSettingsOff): `space-1` under the title, `sunny-tint` with
/// `radius-md`, `space-3` by `space-4` in; the muted bell in `sunny-ink`
/// at `icon-sm`, "Pushes are off for Rounds" in `callout-strong` over
/// "Your choices below are kept for when you turn them on." in `footnote`
/// and `text-muted`, and a small `surface` Turn on at the end, under the
/// words once it would crowd them (`TextAndEnd`).
///
/// It reads the permission again whenever the app comes back to the
/// front, and after Turn on, and unfolds in or folds away (`Unfold`).
class PushesOffBanner extends ConsumerStatefulWidget {
  const PushesOffBanner({super.key});

  @override
  ConsumerState<PushesOffBanner> createState() => _PushesOffBannerState();
}

class _PushesOffBannerState extends ConsumerState<PushesOffBanner> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(pushPermissionStateProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _turnOn() async {
    await turnOnPushes(
      permission: ref.read(pushPermissionProvider),
      devices: ref.read(deviceRegistrationProvider),
    );
    if (mounted) ref.invalidate(pushPermissionStateProvider);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pushPermissionStateProvider).value;
    final off = state != null && state != PushPermissionState.allowed;
    return Unfold(
      open: off,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.space1),
        child: _Banner(onTurnOn: () => unawaited(_turnOn())),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.onTurnOn});

  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          strings.settingsPushesOffTitle(AppConfig.appName),
          style: AppTextStyles.calloutStrong.copyWith(color: c.text),
        ),
        Text(
          strings.settingsPushesOffDetail,
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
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
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.space3,
            horizontal: AppSpacing.space4,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              AppIcon(
                AppIcons.bellOff,
                color: c.sunnyInk,
                size: AppSizes.iconSm,
              ),
              Expanded(
                child: TextAndEnd(
                  text: words,
                  end: AppButton(
                    label: strings.settingsPushesTurnOn,
                    size: AppButtonSize.small,
                    tone: AppButtonTone.surface,
                    onPressed: onTurnOn,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
