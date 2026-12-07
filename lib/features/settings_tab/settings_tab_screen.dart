import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The Settings tab's root (Sprint 16): for now only its large title. Its
/// rows come in their own task.
class SettingsTabScreen extends StatelessWidget {
  const SettingsTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppScreen(
      topBar: AppTopBar.tabRoot(title: strings.tabSettings),
      body: const SizedBox.shrink(),
    );
  }
}
