import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

/// Keeps [listen] alive while [child] is on screen, and only then: as a
/// screen's live updates subscribe while it shows (Sprint 5, "Counts on
/// Who's coming update live").
///
/// A screen is off screen while another page covers it, or its tab isn't
/// the one showing: Flutter turns its tickers off then (`TickerMode`), and
/// so [listen] is let go, and an `autoDispose` provider behind it ends
/// what it opened. It is taken up again when the screen shows once more.
class WhileShown extends ConsumerWidget {
  const WhileShown({super.key, required this.listen, required this.child});

  final ProviderListenable<Object?> listen;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (TickerMode.valuesOf(context).enabled) ref.watch(listen);
    return child;
  }
}
