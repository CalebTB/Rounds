import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat_cards/chat_card_event.dart';
import 'package:rounds/features/chat_cards/host_row.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/l10n/app_locale.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

import '../../support/fake_card_waiting_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';

/// The boards' people (V2ChatCardWaiting): Caleb hosts Leftovers lunch,
/// Sun, Nov 29 at 1 PM; Alex, Mia and Jordan haven't answered.
const caleb = '00000000-0000-4000-8000-000000000001';
const sam = '00000000-0000-4000-8000-000000000002';
const alex = '00000000-0000-4000-8000-000000000003';
const mia = '00000000-0000-4000-8000-000000000005';
const jordan = '00000000-0000-4000-8000-000000000006';
const lunch = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';

const zone = FakeTimeZone.central;

/// Sat, Nov 28, 12:30 PM Central, the day before the lunch.
final saturdayNoon = zone
    .momentAt(const CalendarDay(2026, 11, 28))
    .add(const Duration(hours: 12, minutes: 30));

/// Sun, Nov 29, 1 PM Central.
final lunchStarts = zone
    .momentAt(const CalendarDay(2026, 11, 29))
    .add(const Duration(hours: 13));

const waitingThree = CardWaiting(
  people: [
    CardWaitingPerson(id: alex, name: 'Alex'),
    CardWaitingPerson(id: mia, name: 'Mia'),
    CardWaitingPerson(id: jordan, name: 'Jordan'),
  ],
);

/// The lunch as its card reads it: 5 going, 1 maybe, 6 of 9 answered.
ChatCardEvent lunchCard({
  ChatCardState state = ChatCardState.open,
  EventStart? start,
  int answered = 6,
  int asked = 9,
}) => ChatCardEvent(
  eventId: lunch,
  hostId: caleb,
  title: 'Leftovers lunch',
  state: state,
  start: start ?? StartsAt(lunchStarts),
  placeName: 'Sam’s place',
  counts: const {
    RsvpResponse.going: 5,
    RsvpResponse.maybe: 1,
    RsvpResponse.no: 0,
  },
  faces: const {
    RsvpResponse.going: [sam],
    RsvpResponse.maybe: [],
    RsvpResponse.no: [],
  },
  myAnswer: RsvpResponse.going,
  answered: answered,
  asked: asked,
);

/// The row on the light or dark theme, under a card-like `surface`, in
/// the crew chat's tab, with a fake server and clock. Tapping its words
/// goes to the event page, which reads "Event page".
class HostRowKit {
  HostRowKit({DateTime? now, CardWaiting waiting = waitingThree})
    : clock = FakeClock(now ?? saturdayNoon) {
    server = FakeCardWaitingRepository(clock, held: {lunch: waiting});
  }

  final FakeClock clock;
  late final FakeCardWaitingRepository server;

  final _card = ValueNotifier<ChatCardEvent>(lunchCard());

  /// Shows [card] in place of the one showing, as a live change would.
  set card(ChatCardEvent card) => _card.value = card;

  Future<void> pump(
    WidgetTester tester, {
    ChatCardEvent? card,
    String? viewerId = caleb,
    Brightness brightness = Brightness.light,
    double width = 390,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    if (card != null) _card.value = card;
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 844);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoutes.crew,
      routes: [
        GoRoute(
          path: AppRoutes.crew,
          builder: (context, _) => Scaffold(
            body: ToastHost(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.space4),
                children: [
                  _OnSurface(
                    child: ValueListenableBuilder(
                      valueListenable: _card,
                      builder: (context, event, _) =>
                          HostRow(event: event, viewerId: viewerId),
                    ),
                  ),
                ],
              ),
            ),
          ),
          routes: [
            GoRoute(
              path: '${AppRoutes.eventSegment}/:id',
              builder: (context, state) => Scaffold(
                body: Text('Event page ${state.pathParameters['id']}'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          cardWaitingRepositoryProvider.overrideWithValue(server),
          clockProvider.overrideWithValue(clock),
          phoneTimeZoneProvider.overrideWithValue(zone),
        ],
        child: MaterialApp.router(
          theme: brightness == Brightness.light
              ? AppTheme.light.copyWith(platform: TargetPlatform.iOS)
              : AppTheme.dark.copyWith(platform: TargetPlatform.iOS),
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
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// The event card's ground, as piece 5 draws it: `surface` with its
/// outline, radius-lg, space-4 in.
class _OnSurface extends StatelessWidget {
  const _OnSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppRadii.radiusLg),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.space4),
      child: child,
    ),
  );
}
