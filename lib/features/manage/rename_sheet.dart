import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'manage_outcome.dart';

/// Rename group, from the owner's Group name row. No board draws it: it
/// is the app's one-field sheet (Add a link's shape): "Rename group", the
/// Group name field holding [current] with the keyboard up, and Save
/// under it, `space-4` apart.
///
/// The field stops at `app_config`'s group name limit, as Start a group's
/// does, and Save is turned off while the name is empty or unchanged.
/// Save sends it through [save] and stays, working, until it lands. A
/// refused name says why under the field, in Start a group's words, and
/// the sheet stays. Any other outcome closes the sheet with it, for the
/// screen to act on.
///
/// Completes with the outcome, or null when the sheet was closed first.
Future<ManageOutcome?> showRenameSheet(
  BuildContext context, {
  required String current,
  required Future<ManageOutcome> Function(String name) save,
}) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<ManageOutcome>(
    context: context,
    title: strings.manageRenameTitle,
    builder: (_) => RenameSheet(current: current, save: save),
  );
}

/// The sheet's field and its Save.
class RenameSheet extends ConsumerStatefulWidget {
  const RenameSheet({super.key, required this.current, required this.save});

  final String current;
  final Future<ManageOutcome> Function(String name) save;

  @override
  ConsumerState<RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends ConsumerState<RenameSheet> {
  late final _name = TextEditingController(text: widget.current);
  String? _error;
  int _tries = 0;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canSave {
    final name = _name.text.trim();
    return name.isNotEmpty && name != widget.current;
  }

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    final name = _name.text;
    final max = ref.read(nameLimitsProvider).value?.groupName;
    if (_tooLong(name, max)) return _refuse(name, max);
    setState(() => _saving = true);
    final outcome = await widget.save(name);
    if (!mounted) return;
    if (outcome == ManageOutcome.nameRefused) {
      setState(() => _saving = false);
      return _refuse(name, max);
    }
    Navigator.of(context).pop(outcome);
  }

  void _refuse(String name, int? max) {
    final strings = AppLocalizations.of(context);
    setState(() {
      // Too long is only found when the limit is known.
      _error = max != null && _tooLong(name, max)
          ? strings.joinGroupNameTooLong(max)
          : strings.joinGroupNameRefused;
      _tries++;
    });
  }

  static bool _tooLong(String name, int? max) =>
      max != null && name.trim().runes.length > max;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final max = ref.watch(nameLimitsProvider).value?.groupName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        AppTextField(
          label: strings.manageGroupName,
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          maxLength: max,
          valueMovesLayout: false,
          errorText: _error,
          errorCount: _tries,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _save(),
        ),
        AppButton(
          label: strings.manageRenameSave,
          loadingLabel: strings.manageRenameSaving,
          loading: _saving,
          onPressed: _canSave ? _save : null,
        ),
      ],
    );
  }
}
