import 'package:material_ui/material_ui.dart';

/// Settle up with a person (MvpSettle, MvpSettlePaid, MvpSettleZelle, Motion 6): what you owe them, their pay links and Mark as paid.
///
/// Sprint 10's contract: a builder fills this in from its board.
class SettleScreen extends StatelessWidget {
  const SettleScreen({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
