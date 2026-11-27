import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../theme/theme.dart';
import '../../widgets/widgets.dart';
import 'sign_in_as_controller.dart';
import 'test_people.dart';

/// The stand-in's first screen until Sprint 4: pick one of the seven test
/// people to open the app as them. Development builds only.
class SignInAsScreen extends StatelessWidget {
  const SignInAsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: ToastHost(
        child: AppScreen(
          topBar: AppTopBar.tabRoot(title: strings.signInAsTitle),
          body: const _People(),
        ),
      ),
    );
  }
}

class _People extends ConsumerWidget {
  const _People();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final signingIn = ref.watch(signInAsControllerProvider);
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space4,
          AppSpacing.space2,
          AppSpacing.space4,
          AppSpacing.space6,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.contentMax),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space4,
                children: [
                  Text(
                    strings.signInAsNote,
                    style: AppTextStyles.callout.copyWith(color: c.textMuted),
                  ),
                  AppListGroup(
                    children: [
                      for (var i = 0; i < testPeople.length; i++)
                        _PersonRow(
                          person: testPeople[i],
                          order: i,
                          signingIn: signingIn,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonRow extends ConsumerWidget {
  const _PersonRow({
    required this.person,
    required this.order,
    required this.signingIn,
  });

  final TestPerson person;
  final int order;
  final String? signingIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final busy = signingIn == person.id;
    return AppListRow(
      // First name only: the email is always <name>@example.test, and it
      // can't wrap on a small phone at the largest text size.
      title: person.firstName,
      leading: AppAvatar(
        name: person.firstName,
        color: AvatarColor.forJoinOrder(order),
      ),
      // The row draws its own chevron while it can be tapped.
      trailing: busy
          ? CirclesLoader(
              colors: MarkColors.on(c, c.surface),
              size: LoaderSize.button,
            )
          : null,
      // The others keep their chevron while one signs in, so nothing jumps;
      // the controller ignores a second pick until the first lands.
      onTap: busy ? null : () => _pick(context, ref),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final toasts = ToastHost.of(context);
    final strings = AppLocalizations.of(context);
    final error = await ref
        .read(signInAsControllerProvider.notifier)
        .pick(person);
    if (error == null || !context.mounted) return;
    toasts.show(
      AppToastMessage.problem(
        strings.signInAsFailed(person.firstName),
        onRetry: () => _pick(context, ref),
      ),
    );
  }
}
