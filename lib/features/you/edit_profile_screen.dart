import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/photos/photo_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../member/member_skeleton.dart';
import '../money/money_providers.dart';
import '../profile/birthday_fields.dart';
import 'edit_profile_form.dart';
import 'edit_profile_view.dart';
import 'you_providers.dart';

/// Edit profile (MvpYouEdit): rises over Your profile with no tab bar,
/// Cancel, the title and Save in the top bar.
///
/// It opens with your profile as saved, the year and the switch included.
/// Save stays `text-subtle` until something changed and every field is
/// right; while it saves it reads "Saving" and nothing can be typed. Saved,
/// it goes back to Your profile, which reads everything again. A save that
/// fails says so in a problem toast with Retry, and everything typed stays.
/// Cancel just closes, as the board has no ask.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  EditProfileForm? _form;
  final _nameFocus = FocusNode();
  final _dayFocus = FocusNode();
  final _yearFocus = FocusNode();
  final _birthdayKey = GlobalKey<BirthdayFieldsState>();

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  @override
  void dispose() {
    _nameFocus.dispose();
    _dayFocus.dispose();
    _yearFocus.dispose();
    _form?.dispose();
    super.dispose();
  }

  /// The form, made once Edit profile's values are in.
  EditProfileForm? _formFrom(AsyncValue<EditProfileStart> start) {
    final made = _form;
    final me = ref.read(currentPersonProvider)?.id;
    final values = start.value;
    if (made != null || values == null || me == null) return made;
    final form = EditProfileForm(
      personId: me,
      start: values,
      you: ref.read(youRepositoryProvider),
      money: ref.read(moneyRepositoryProvider),
      photos: () => ref.read(profilePhotoStoreProvider),
      nameLimit: () => ref.read(nameLimitsProvider).value?.firstName,
      clock: ref.read(clockProvider),
    );
    void whenLeft(FocusNode node, VoidCallback left) =>
        node.addListener(() => node.hasFocus ? null : left());
    whenLeft(_nameFocus, form.profile.nameLeft);
    whenLeft(_dayFocus, form.profile.dayLeft);
    whenLeft(_yearFocus, form.profile.yearLeft);
    return _form = form;
  }

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.youOn(AppRoutes.home));
    }
  }

  Future<void> _save() async {
    final form = _form;
    if (form == null) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    final photoChanged = form.newPhoto != null || form.photoRemoved;
    final outcome = await form.save();
    if (!mounted) return;
    switch (outcome) {
      case EditOutcome.saved:
        _readAgain(photoChanged: photoChanged);
        _close();
      case EditOutcome.unreachable:
        _toasts?.show(
          AppToastMessage.problem(
            AppLocalizations.of(context).editProfileSaveFailed,
            onRetry: () => unawaited(_save()),
          ),
        );
      case EditOutcome.invalid:
      case EditOutcome.nameRefused:
      case EditOutcome.busy:
        break;
    }
  }

  /// What shows your name, birthday, pay links or photo reads them again.
  void _readAgain({required bool photoChanged}) {
    final me = ref.read(currentPersonProvider)?.id;
    final groupId = ref.read(currentGroupIdProvider);
    ref.invalidate(youProfileProvider);
    if (me != null) ref.invalidate(payLinksProvider(me));
    if (groupId != null) ref.invalidate(crewGroupProvider(groupId));
    if (photoChanged) ref.invalidate(profilePhotoPathsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    // Rebuilds once the name limit arrives, so the field stops at it.
    ref.watch(nameLimitsProvider);
    final start = ref.watch(editProfileStartProvider);
    final form = _formFrom(start);
    final me = ref.watch(currentPersonProvider)?.id;
    final groupId = ref.watch(currentGroupIdProvider);
    final group = groupId == null
        ? null
        : ref.watch(crewGroupProvider(groupId)).value;
    final order = me == null ? null : group?.member(me)?.joinOrder;
    return Scaffold(
      body: ListenableBuilder(
        listenable: form ?? const AlwaysStoppedAnimation(0),
        builder: (context, body) => AppScreen(
          topBar: AppTopBar.form(
            title: strings.editProfileTitle,
            onCancel: _close,
            actionLabel: form?.saving ?? false
                ? strings.editProfileSaving
                : strings.editProfileSave,
            onAction: form?.canSave ?? false ? () => unawaited(_save()) : null,
          ),
          body: body!,
        ),
        // Outside the tabs, so its own toast host, as setup's screens have.
        child: ToastHost(
          child: LoadView(
            hasContent: form != null,
            failed: start.hasError && form == null,
            working: start.isLoading,
            content: (context) => ListenableBuilder(
              listenable: form!,
              builder: (context, view) => AbsorbPointer(
                key: _toastArea,
                absorbing: form.saving,
                child: view,
              ),
              child: EditProfileView(
                form: form,
                color: order == null
                    ? AvatarColor.plum
                    : AvatarColor.forJoinOrder(order),
                nameFocus: _nameFocus,
                dayFocus: _dayFocus,
                yearFocus: _yearFocus,
                birthdayKey: _birthdayKey,
              ),
            ),
            loading: (context) => const MemberSkeleton(money: true),
            failure: (context, {required onRetry, required retrying}) =>
                AppCenteredBody(
                  child: ErrorState(
                    title: strings.editProfileLoadFailedTitle,
                    message: strings.editProfileLoadFailedMessage,
                    retrying: retrying,
                    onRetry: onRetry,
                  ),
                ),
            onRetry: () => ref.invalidate(editProfileStartProvider),
          ),
        ),
      ),
    );
  }
}
