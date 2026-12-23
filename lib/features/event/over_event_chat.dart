import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import 'event_tab.dart';

/// [child], a page a grey line opens over its event's chat at the path
/// [chat], on the router's root navigator, with no tab bar, as the chat has
/// none (Motion 52). As `overCrewChat` does, it brings its own page behind
/// it, so its words are drawn in the app's style, and names where it sits
/// (`EventTab.overEventChat`), so its back reads "Chat". It has its own
/// toasts, as the chat under it does, for a pull down that fails.
Widget overEventChat({required String chat, required Widget child}) => Scaffold(
  body: ToastHost(
    child: EventTabScope(tab: EventTab.overEventChat(chat), child: child),
  ),
);
