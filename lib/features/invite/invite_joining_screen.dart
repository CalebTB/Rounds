import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'invite_joining_controller.dart';

/// Where someone who tapped Join on an invite waits while it is used
/// (Sprint 13). No board draws it: it looks like the setup waiting place,
/// the circles loader on `bg` once the wait passes `LoadingTiming.quietFor`,
/// and the shared error state with Try again when the server can't be
/// reached.
class InviteJoiningScreen extends ConsumerStatefulWidget {
  const InviteJoiningScreen({super.key});

  @override
  ConsumerState<InviteJoiningScreen> createState() =>
      _InviteJoiningScreenState();
}

class _InviteJoiningScreenState extends ConsumerState<InviteJoiningScreen> {
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _join());
  }

  Future<void> _join() async {
    if (!mounted) return;
    final place = await ref.read(inviteJoiningProvider.notifier).join();
    if (mounted && place != null) context.go(place);
  }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await _join();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final Widget middle = switch (ref.watch(inviteJoiningProvider)) {
      InviteJoiningState.unreachable => ErrorState(
        title: strings.inviteJoiningFailedTitle,
        message: strings.inviteJoiningFailedMessage,
        retrying: _retrying,
        onRetry: _retry,
      ),
      InviteJoiningState.joining => QuietStart(
        child: CirclesLoader(
          colors: MarkColors.on(c, c.bg),
          size: LoaderSize.launch,
        ),
      ),
    };
    return Scaffold(
      body: ColoredBox(
        color: c.bg,
        child: SafeArea(child: AppCenteredBody(child: middle)),
      ),
    );
  }
}
