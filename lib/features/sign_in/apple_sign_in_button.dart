import 'package:flutter/widgets.dart';

/// Continue with Apple (Sprint 13): Apple's own button, which signs in
/// through `AppleSignIn` and shows its own failure. Nothing when the phone
/// doesn't offer it. Welcome and the invite link's Make your account sheet
/// use it.
class AppleSignInButton extends StatelessWidget {
  const AppleSignInButton({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
