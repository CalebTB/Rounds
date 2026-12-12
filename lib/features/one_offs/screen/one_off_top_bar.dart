import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/account_button.dart';
import '../../../core/widgets/widgets.dart';
import '../../groups/selector/group_selector.dart';
import '../../inbox/bell_button.dart';

/// The top bar of a one-off's tabs (V2OneOffInside, V2OneOffGuests): the
/// group selector naming the one-off, the bell, and your profile circle,
/// as in a group (Caleb, Dec 12). The tab's own title goes under it.
class OneOffTopBar extends ConsumerWidget {
  const OneOffTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppTopBar.home(
    actions: const [BellButton(), AccountButton()],
    selector: groupSelectorOf(ref),
  );
}
