import 'package:material_ui/material_ui.dart';

/// A member's profile (MvpMember): their birthday, and Block and Report in
/// the More menu. Sprint 8, Builder A builds it.
class MemberScreen extends StatelessWidget {
  const MemberScreen({super.key, required this.personId});

  /// Whose profile it is.
  final String personId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
