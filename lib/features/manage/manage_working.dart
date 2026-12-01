import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The end of a Group settings row while its change is on its way: the
/// circles loader at the button size, in place of the chevron (Caleb,
/// Dec 1). No board draws it; the Loading README's in-place loader is the
/// nearest. Screen readers hear "Loading" once.
class ManageWorking extends StatelessWidget {
  const ManageWorking({super.key});

  @override
  Widget build(BuildContext context) => CirclesLoader(
    colors: MarkColors.on(context.colors, context.colors.surface),
    size: LoaderSize.button,
  );
}
