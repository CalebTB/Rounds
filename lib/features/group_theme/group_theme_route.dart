import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/push_page.dart';
import 'group_theme_screen.dart';

/// The last part of the picker's location, under the Group settings it was
/// opened from.
const _segment = 'theme';

/// The theme picker, pushed over a Group settings page: it goes in the
/// `routes` of every one of them. [groupIdParameter] is the name of the
/// path parameter with the group's id, where that Group settings has one;
/// without it the picker is the selected group's.
GoRoute groupThemeRoute({String? groupIdParameter}) => GoRoute(
  path: _segment,
  pageBuilder: (context, state) => pushPage(
    state,
    GroupThemeScreen(
      groupId: groupIdParameter == null
          ? null
          : state.pathParameters[groupIdParameter],
    ),
  ),
);

/// Opens the picker over the Group settings at [context], in its tab, so
/// back comes here again.
Future<void> openGroupTheme(BuildContext context) => context.push<void>(
  '${GoRouterState.of(context).matchedLocation}/$_segment',
);
