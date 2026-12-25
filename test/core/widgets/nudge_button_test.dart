// The Nudge pill (MvpGuests, MvpSantaHost) and Motion 12 · Nudge: a tap
// sends the paper plane off, the button can't be tapped while it sends,
// and it settles into a quiet "Nudged"; the faces hold one width; with
// Reduce Motion on no plane flies and the faces only crossfade; disabled,
// it can't be tapped; and in a row it keeps the row `row-min` tall.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/real_font.dart';
import 'harness.dart';

final AppLocalizations strings = lookupAppLocalizations(const Locale('en'));

/// A Nudge whose state the test sets, counting its taps.
class _Host extends StatefulWidget {
  const _Host({required this.enabled, this.keepsWidth = true});

  final bool enabled;
  final bool keepsWidth;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  NudgeButtonState state = NudgeButtonState.ready;
  int taps = 0;

  void set(NudgeButtonState next) => setState(() => state = next);

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: NudgeButton(
      state: state,
      onPressed: widget.enabled
          ? () {
              taps++;
              set(NudgeButtonState.sending);
            }
          : null,
      semanticLabel: 'Nudge Alex',
      nudgedSemanticLabel: 'You nudged Alex',
      keepsWidth: widget.keepsWidth,
    ),
  );
}

_HostState _host(WidgetTester tester) => tester.state(find.byType(_Host));

Future<void> pumpNudge(
  WidgetTester tester, {
  bool enabled = true,
  bool reduceMotion = false,
  bool keepsWidth = true,
}) => pumpComponent(
  tester,
  _Host(enabled: enabled, keepsWidth: keepsWidth),
  reduceMotion: reduceMotion,
);

double faceOpacity(WidgetTester tester, String words) => tester
    .widget<KeptOpacity>(
      find
          .ancestor(of: find.text(words), matching: find.byType(KeptOpacity))
          .first,
    )
    .opacity;

Finder get plane => find.byWidgetPredicate(
  (widget) => widget is AppIcon && widget.icon == AppIcons.plane,
);

Size buttonSize(WidgetTester tester) =>
    tester.getSize(find.byType(NudgeButton));

void main() {
  // Text measured at real widths, so the row's words leave Nudge room.
  setUpAll(loadRoboto);

  testWidgets('ready, it reads Nudge in `text` on `fill`, `button-sm` tall', (
    tester,
  ) async {
    await pumpNudge(tester);
    expect(faceOpacity(tester, strings.nudgeButton), 1);
    expect(faceOpacity(tester, strings.nudgeButtonNudged), 0);
    final words = tester.widget<Text>(find.text(strings.nudgeButton));
    expect(words.style?.color, AppColors.light.text);
    expect(buttonSize(tester).height, AppSizes.buttonSm);
    expect(find.bySemanticsLabel('Nudge Alex'), findsOneWidget);
  });

  testWidgets('not keeping its width, it is as wide as Nudge at rest, as the '
      'boards draw it, and grows to Nudged as it settles, its words never '
      'scaled (MvpPollHost, Sprint 7)', (tester) async {
    await pumpNudge(tester);
    final held = buttonSize(tester).width;
    await pumpNudge(tester, keepsWidth: false);
    await tester.pumpAndSettle();
    final resting = buttonSize(tester).width;
    final label = tester.getSize(find.text(strings.nudgeButton)).width;
    expect(resting, closeTo(label + 2 * AppSpacing.space4, 0.5));
    expect(resting, lessThan(held));

    final nudged = tester.getSize(find.text(strings.nudgeButtonNudged));
    _host(tester).set(NudgeButtonState.nudged);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    final growing = buttonSize(tester).width;
    expect(growing, greaterThan(resting));
    expect(growing, lessThan(held));
    expect(tester.getSize(find.text(strings.nudgeButtonNudged)), nudged);

    await tester.pumpAndSettle();
    expect(buttonSize(tester).width, held);
  });

  testWidgets('not keeping its width, with Reduce Motion on it is Nudged\'s '
      'width at once', (tester) async {
    await pumpNudge(tester);
    final held = buttonSize(tester).width;
    await pumpNudge(tester, keepsWidth: false, reduceMotion: true);
    await tester.pumpAndSettle();
    _host(tester).set(NudgeButtonState.nudged);
    await tester.pump();
    await tester.pump();
    expect(buttonSize(tester).width, held);
  });

  testWidgets('a tap sends it once and the plane flies off, then it '
      'settles into Nudged, which can\'t be tapped', (tester) async {
    await pumpNudge(tester);
    final width = buttonSize(tester).width;
    await tester.tap(find.byType(NudgeButton));
    await tester.pump();
    expect(_host(tester).taps, 1);
    expect(_host(tester).state, NudgeButtonState.sending);

    // Midway the plane is on its way, up and to the end.
    await tester.pump(AppDurations.durationSlow ~/ 2);
    expect(plane, findsOneWidget);
    final middle = tester.getCenter(find.byType(NudgeButton));
    final flying = tester.getCenter(plane);
    expect(flying.dx, greaterThan(middle.dx));
    expect(flying.dy, lessThan(middle.dy));

    // Sending, it can't be tapped again.
    await tester.tap(find.byType(NudgeButton), warnIfMissed: false);
    expect(_host(tester).taps, 1);

    await tester.pump(AppDurations.durationSlow);
    expect(plane, findsNothing);

    _host(tester).set(NudgeButtonState.nudged);
    await tester.pumpAndSettle();
    expect(faceOpacity(tester, strings.nudgeButton), 0);
    expect(faceOpacity(tester, strings.nudgeButtonNudged), 1);
    final quiet = tester.widget<Text>(find.text(strings.nudgeButtonNudged));
    expect(quiet.style?.color, AppColors.light.textSubtle);
    expect(buttonSize(tester).width, width);
    expect(find.bySemanticsLabel('You nudged Alex'), findsOneWidget);

    await tester.tap(find.byType(NudgeButton), warnIfMissed: false);
    expect(_host(tester).taps, 1);
  });

  testWidgets('a failed send puts Nudge back, ready again', (tester) async {
    await pumpNudge(tester);
    await tester.tap(find.byType(NudgeButton));
    await tester.pumpAndSettle();
    _host(tester).set(NudgeButtonState.ready);
    await tester.pumpAndSettle();
    expect(faceOpacity(tester, strings.nudgeButton), 1);
    await tester.tap(find.byType(NudgeButton));
    expect(_host(tester).taps, 2);
  });

  testWidgets('with Reduce Motion on, no plane flies and nothing scales: '
      'the faces only crossfade', (tester) async {
    await pumpNudge(tester, reduceMotion: true);
    await tester.tap(find.byType(NudgeButton));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(plane, findsNothing);

    _host(tester).set(NudgeButtonState.nudged);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    for (final scale in tester.widgetList<Transform>(
      find.descendant(
        of: find.byType(NudgeButton),
        matching: find.byType(Transform),
      ),
    )) {
      expect(scale.transform.getMaxScaleOnAxis(), closeTo(1, 0.001));
    }
    final halfway = tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.text(strings.nudgeButtonNudged),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;
    expect(halfway, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(faceOpacity(tester, strings.nudgeButtonNudged), 1);
  });

  testWidgets('disabled, as offline, it shows Nudge in `text-subtle` and '
      'takes no tap', (tester) async {
    await pumpNudge(tester, enabled: false);
    await tester.pumpAndSettle();
    final words = tester.widget<Text>(find.text(strings.nudgeButton));
    expect(words.style?.color, AppColors.light.textSubtle);
    await tester.tap(find.byType(NudgeButton), warnIfMissed: false);
    await tester.pump();
    expect(_host(tester).taps, 0);
    expect(plane, findsNothing);
  });

  testWidgets('with onNudged, once Nudged it still takes a tap in its quiet '
      'look, which sends nothing and flies no plane', (tester) async {
    var sent = 0;
    var opened = 0;
    Widget opens(NudgeButtonState state, {bool enabled = true}) => Align(
      alignment: AlignmentDirectional.centerEnd,
      child: NudgeButton(
        state: state,
        onPressed: enabled ? () => sent++ : null,
        onNudged: enabled ? () => opened++ : null,
      ),
    );
    await pumpComponent(tester, opens(NudgeButtonState.ready));
    await tester.tap(find.byType(NudgeButton));
    await tester.pump(AppDurations.durationSlow ~/ 2);
    expect((sent, opened), (1, 0));
    expect(plane, findsOneWidget);
    await tester.pumpAndSettle();

    await pumpComponent(tester, opens(NudgeButtonState.nudged));
    await tester.pumpAndSettle();
    expect(faceOpacity(tester, strings.nudgeButtonNudged), 1);
    final quiet = tester.widget<Text>(find.text(strings.nudgeButtonNudged));
    expect(quiet.style?.color, AppColors.light.textSubtle);
    await tester.tap(find.byType(NudgeButton));
    await tester.pump();
    expect((sent, opened), (1, 1));
    expect(plane, findsNothing);

    // Off, as offline, it takes no tap either way.
    await pumpComponent(tester, opens(NudgeButtonState.nudged, enabled: false));
    await tester.tap(find.byType(NudgeButton), warnIfMissed: false);
    await tester.pump();
    expect((sent, opened), (1, 1));
  });

  testWidgets('at the end of a list row, the row is no taller than one '
      'without it, as the boards draw it', (tester) async {
    AppListRow row({Widget? trailing}) => AppListRow(
      title: 'Alex',
      subtitle: 'Invited 5 days ago',
      leading: const AppAvatar(name: 'Alex', color: AvatarColor.lavender),
      trailing: trailing,
    );
    await pumpComponent(
      tester,
      AppListGroup(
        children: [
          row(),
          row(
            trailing: NudgeButton(
              state: NudgeButtonState.ready,
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
    final rows = find.byType(AppListRow);
    expect(tester.getSize(rows.last).height, tester.getSize(rows.first).height);
  });
}
