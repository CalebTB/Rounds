import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/tour/run/tour_stage.dart';
import 'package:rounds/features/tour/tour_anchor.dart';
import 'package:rounds/features/tour/tour_runner.dart';
import 'package:rounds/features/tour/tour_stop.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

/// Part B's sample stops on a test screen of its own (tour-1 plan, Part B):
/// two in a top bar, one never on screen, one low on Home, one on the tab
/// bar, and one far down the Crew tab's list that has to scroll. The real
/// stops are Part D's; their boards' goldens come at the join.
///
/// The screen is drawn where the boards draw it on a 390 × 844 phone: the
/// top bar at 54, the pill 174 wide, New event 36 square at 294, the
/// answers 334 × 44 at 28, 515, and the tab bar 49 tall above the home
/// indicator's 34.

const sampleTabs = [
  AppRoutes.home,
  AppRoutes.events,
  AppRoutes.crew,
  AppRoutes.money,
];

TourStop sampleStop(
  String id,
  TourAnchorId anchor, {
  String tab = AppRoutes.home,
  String? line,
  bool shows = true,
  TargetPlatform? onlyOn,
}) => TourStop(
  id: id,
  feature: 'Sample',
  tab: tab,
  anchor: anchor,
  title: (_) => 'Title $id',
  line: (_) => line ?? 'What you can do with $id, in one line.',
  showsWhen: (_) => shows,
  since: '1.6.0',
  onlyOn: onlyOn,
);

/// The sample tour, in order. `bell` is never wrapped, so it is skipped
/// when reached; `hidden` doesn't show and `elsewhere` is for another kind
/// of phone, so neither is counted.
final sampleStops = [
  sampleStop('groups', TourAnchorId.groupSelector),
  sampleStop('hidden', TourAnchorId.tabMoney, shows: false),
  sampleStop('new', TourAnchorId.newEvent),
  sampleStop('bell', TourAnchorId.bell),
  sampleStop(
    'elsewhere',
    TourAnchorId.tabEvents,
    onlyOn: TargetPlatform.fuchsia,
  ),
  sampleStop('reply', TourAnchorId.homeReply),
  sampleStop('crew', TourAnchorId.tabCrew, tab: AppRoutes.crew),
  sampleStop('circles', TourAnchorId.crewCircles, tab: AppRoutes.crew),
];

/// The sample screen's tabs, as the tour sees them.
class SampleStage implements TourStage {
  SampleStage(this.index);

  final ValueNotifier<int> index;
  final opened = <String>[];

  @override
  String? get currentTab => sampleTabs[index.value];

  @override
  Future<void> openTab(String path) async {
    opened.add(path);
    index.value = sampleTabs.indexOf(path);
    await Future<void>.delayed(AppDurations.durationFast);
  }
}

/// What a sample run gives the test.
class SampleWorld {
  SampleWorld(this.stage, this.anchors, this.taps);

  final SampleStage stage;
  final TourAnchors anchors;

  /// Each control's name, once per tap that reached it.
  final List<String> taps;

  late BuildContext home;
  Future<void>? run;
}

/// Pumps the sample screen and returns its world. [start] plays the
/// tour over it.
Future<SampleWorld> pumpSample(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  FakeViewPadding safeArea = const FakeViewPadding(top: 54, bottom: 34),
  double textScale = 1,
  bool reduceMotion = false,
  bool dark = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = safeArea
    ..viewPadding = safeArea;
  addTearDown(tester.view.reset);
  final world = SampleWorld(SampleStage(ValueNotifier(0)), TourAnchors(), []);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [tourAnchorsProvider.overrideWithValue(world.anchors)],
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: (phone, _) => appLocaleFor(phone),
        builder: (context, page) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: page!,
        ),
        home: _SampleScreen(world),
      ),
    ),
  );
  return world;
}

/// Plays the sample tour from [from] and lets it settle on its first tip.
Future<void> startSample(
  WidgetTester tester,
  SampleWorld world, {
  TourStart from = TourStart.offer,
  List<TourStop>? stops,
}) async {
  world.run = TourRunner(
    stops: stops ?? sampleStops,
    stageOf: (_) => world.stage,
  ).start(world.home, from: from);
  await tester.pumpAndSettle();
}

class _SampleScreen extends StatelessWidget {
  const _SampleScreen(this.world);

  final SampleWorld world;

  Widget _tap(String name, Widget child) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => world.taps.add(name),
    child: child,
  );

  Widget _block(double height) => Container(
    height: height,
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.light.surface,
      borderRadius: BorderRadius.circular(20),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Builder(
      builder: (context) {
        world.home = context;
        return ValueListenableBuilder<int>(
          valueListenable: world.stage.index,
          builder: (context, index, _) => Column(
            children: [
              const SizedBox(height: 54),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      TourAnchor(
                        id: TourAnchorId.groupSelector,
                        child: _tap(
                          'pill',
                          const SizedBox(width: 174, height: 44),
                        ),
                      ),
                      const Spacer(),
                      TourAnchor(
                        id: TourAnchorId.newEvent,
                        child: _tap(
                          'new',
                          const SizedBox(width: 36, height: 36),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: TabCrossfade(
                  index: index,
                  children: [
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      children: [
                        _block(300),
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(top: 81),
                          child: TourAnchor(
                            id: TourAnchorId.homeReply,
                            child: _tap('reply', const SizedBox(height: 44)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox.expand(),
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      children: [
                        _block(700),
                        TourAnchor(
                          id: TourAnchorId.crewCircles,
                          child: _tap('circles', const SizedBox(height: 200)),
                        ),
                        _block(100),
                      ],
                    ),
                    const SizedBox.expand(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
    bottomNavigationBar: Padding(
      padding: const EdgeInsets.only(bottom: 34),
      child: SizedBox(
        height: 49,
        child: Row(
          children: [
            for (final tab in sampleTabs)
              Expanded(
                child: tab == AppRoutes.crew
                    ? TourAnchor(
                        id: TourAnchorId.tabCrew,
                        child: _tap('crew tab', const SizedBox.expand()),
                      )
                    : const SizedBox.expand(),
              ),
          ],
        ),
      ),
    ),
  );
}
