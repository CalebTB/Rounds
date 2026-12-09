import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/under_the_form.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'circle.dart';
import 'circle_failure.dart';
import 'circle_form.dart';
import 'circle_form_view.dart';
import 'circle_problem_words.dart';
import 'circles_providers.dart';
import 'delete_circle_sheet.dart';

/// New circle or Edit circle once the group has loaded (V2CircleNew): the
/// fields (`CircleFormView`) scroll, and Create circle, or Save, is pinned
/// under them, pressable once there is a name and someone picked.
///
/// Create opens the new circle in the Crew tab; Save goes back to it.
/// Delete circle asks first (`askToDeleteCircle`), then goes back to Crew
/// and says so there. One that doesn't go through says why in a problem
/// toast with Retry, above the button (`circleProblemWords`); a circle
/// that has gone meanwhile closes the form back to Crew and says so there.
class CircleFormPage extends ConsumerStatefulWidget {
  const CircleFormPage({
    super.key,
    required this.groupId,
    required this.group,
    required this.personId,
    this.circle,
  });

  final String groupId;
  final CrewGroup group;
  final String? personId;

  /// The circle being changed; null for a new one.
  final Circle? circle;

  @override
  ConsumerState<CircleFormPage> createState() => _CircleFormPageState();
}

class _CircleFormPageState extends ConsumerState<CircleFormPage> {
  late final CircleForm _form = switch (widget.circle) {
    final circle? => CircleForm.of(
      circle,
      personId: widget.personId,
      stillIn: {for (final member in widget.group.members) member.id},
    ),
    null => CircleForm.empty(),
  };
  late final _name = TextEditingController(text: _form.name);

  /// Inside the toast host, so a toast can be shown from here.
  final _toastArea = GlobalKey();

  ToastController? get _toasts {
    final area = _toastArea.currentContext;
    return area == null ? null : ToastHost.maybeOf(area);
  }

  @override
  void dispose() {
    _form.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.ready) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    _form.working = true;
    final repository = ref.read(circlesRepositoryProvider);
    final people = [..._form.picked];
    final id = _form.circleId;
    try {
      final saved = id == null
          ? await repository
                .create(
                  groupId: widget.groupId,
                  name: _form.name,
                  personIds: people,
                )
                .timeout(LoadingTiming.giveUpAfter)
          : await repository
                .update(circleId: id, name: _form.name, personIds: people)
                .timeout(LoadingTiming.giveUpAfter)
                .then((_) => id);
      if (!mounted) return;
      ref.invalidate(groupCirclesProvider(widget.groupId));
      if (id == null) {
        context.go(AppRoutes.crewCircle(saved));
      } else {
        _close();
      }
    } on CircleFailure catch (failure) {
      _refused(failure.problem, retry: _save);
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      _refused(CircleProblem.unreachable, retry: _save);
    }
  }

  Future<void> _delete({bool asked = false}) async {
    final id = _form.circleId;
    if (id == null || _form.working) return;
    _toasts?.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    if (!asked && !await askToDeleteCircle(context)) return;
    if (!mounted) return;
    _form.working = true;
    void retry() => _delete(asked: true);
    try {
      await ref
          .read(circlesRepositoryProvider)
          .delete(id)
          .timeout(LoadingTiming.giveUpAfter);
      if (!mounted) return;
      _leaveToCrew(AppLocalizations.of(context).circleDeleted, problem: false);
    } on CircleFailure catch (failure) {
      _refused(failure.problem, retry: retry, deleting: true);
    } on Exception {
      _refused(CircleProblem.unreachable, retry: retry, deleting: true);
    }
  }

  void _refused(
    CircleProblem problem, {
    required VoidCallback retry,
    bool deleting = false,
  }) {
    if (!mounted) return;
    _form.working = false;
    final strings = AppLocalizations.of(context);
    final words = circleProblemWords(strings, problem, deleting: deleting);
    if (problem == CircleProblem.circleNotFound) {
      return _leaveToCrew(words, problem: true);
    }
    _toasts?.show(AppToastMessage.problem(words, onRetry: retry));
  }

  /// Back to the Crew tab, past the circle, saying [words] there.
  void _leaveToCrew(String words, {required bool problem}) {
    final router = GoRouter.of(context);
    final toasts = UnderTheForm.toasts(router);
    final container = ProviderScope.containerOf(context);
    void reload() => container.invalidate(groupCirclesProvider(widget.groupId));
    reload();
    router.go(AppRoutes.crew);
    toasts?.show(
      problem
          ? AppToastMessage.problem(words, onRetry: reload)
          : AppToastMessage.confirm(words),
    );
  }

  /// Back to the circle, or to Crew when the form was opened straight.
  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.crew);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      // Inside the body's toast host, so toasts rise above the button.
      content: ListenableBuilder(
        listenable: _form,
        builder: (context, fields) => AbsorbPointer(
          key: _toastArea,
          absorbing: _form.working,
          child: fields,
        ),
        child: CircleFormView(
          form: _form,
          group: widget.group,
          personId: widget.personId,
          nameController: _name,
          nameMaxLength: ref.watch(nameLimitsProvider).value?.circleName,
          onDelete: _form.isNew ? null : _delete,
        ),
      ),
      action: ListenableBuilder(
        listenable: _form,
        builder: (context, _) => AppButton(
          label: _form.isNew
              ? strings.circleFormCreate
              : strings.circleFormSave,
          loading: _form.working,
          loadingLabel: _form.isNew
              ? strings.circleFormCreating
              : strings.circleFormSaving,
          onPressed: _form.ready ? _save : null,
        ),
      ),
    );
  }
}
