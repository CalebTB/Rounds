import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/group_limits_providers.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/my_groups.dart';
import 'search_body.dart';
import 'search_field.dart';
import 'search_from.dart';
import 'search_open_motion.dart';
import 'search_providers.dart';

/// Search in one group (V2SearchEmpty to V2SearchLarge; search-1): the
/// field with Cancel, and under it what was found (`SearchBody`). It
/// covers the tabs, and the field takes typing at once.
///
/// Only a group with Rounds+ has it. While it shows, the group's limits
/// are kept current (`liveGroupLimitsProvider`), and when Rounds+ ends,
/// or the server says it has (RD105), it closes the way Cancel does, with
/// no word (plan, Decided 14 and 17).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, required this.groupId, required this.from});

  final String groupId;

  /// The screen whose glass opened it.
  final SearchFrom from;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _typed = TextEditingController();
  final _focus = FocusNode();
  bool _closing = false;

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Closes search the way Cancel does. When Rounds+ ended while a page
  /// is open over it, it waits until it is the one on top again.
  void _close() {
    if (_closing || !mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _closing = true;
    _focus.unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final groupId = widget.groupId;
    final search = searchControllerProvider(groupId);
    ref.listen(search.select((state) => state.closed), (_, closed) {
      if (closed) _close();
    });
    // A no the phone is sure of: Rounds+ has ended. A phone that doesn't
    // know yet leaves search open.
    final ended = ref.watch(groupHasPlusProvider(groupId)).value == false;
    if (ended || ref.watch(search.select((state) => state.closed))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    }
    final groups = ref.watch(myGroupsProvider).value ?? const [];
    final name = [
      for (final group in groups)
        if (group.groupId == groupId) group.name,
    ].firstOrNull;
    final strings = AppLocalizations.of(context);
    // Opened from a glass, the route draws the ground, under the pill
    // that grows into the field (Motion 76).
    final grows = SearchOpenMotion.maybeOf(context)?.grows ?? false;
    return Scaffold(
      backgroundColor: grows ? Colors.transparent : context.colors.bg,
      body: ToastHost(
        child: WhileShown(
          listen: liveGroupLimitsProvider(groupId),
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SearchHeader(
                  controller: _typed,
                  focusNode: _focus,
                  hint: name == null
                      ? strings.searchGlass
                      : strings.searchFieldHint(name),
                  onChanged: ref.read(search.notifier).type,
                  onCancel: _close,
                ),
                Expanded(
                  child: SearchBody(groupId: groupId, from: widget.from),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
