import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../groups/selector/group_selector.dart';
import '../../inbox/bell_button.dart';

/// The top bar of a one-off's tabs (V2OneOffInside, V2OneOffGuests,
/// V2OneOffSettings): the group selector naming the one-off, and the bell.
/// The tab's own title goes under it.
class OneOffTopBar extends ConsumerWidget {
  const OneOffTopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppTopBar.home(
    actions: const [BellButton()],
    selector: groupSelectorOf(ref),
  );
}
