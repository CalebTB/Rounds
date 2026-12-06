import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/launch/intro_lift.dart';
import '../../core/launch/intro_mark.dart';
import '../../core/launch/intro_rise.dart';
import '../../core/launch/launch_providers.dart';
import '../../core/launch/rising_letters.dart';
import '../../core/launch/welcome_intro.dart';
import '../../core/launch/welcome_intro_signal.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'welcome_actions.dart';

/// Welcome (MvpWelcome): where a signed-out person lands. On `plum`, the
/// mark and the wordmark with the line under them in the middle, and the
/// ways in at the bottom (`WelcomeActions`).
///
/// The Terms and Privacy line under Log in shows once the terms page
/// exists (`AppConfig.termsPage`; held back in Sprint 4, decision 4, and
/// added in Sprint 15).
///
/// It is light in both themes (design system README, `DarkWelcome`): the
/// whole screen sits in `KeepLight` (Sprint 14).
///
/// The status bar's clock and icons are light over the plum while it shows
/// (`SystemBars.onPlum`); every other screen has its theme's.
///
/// When the text is large or the phone small it scrolls, the buttons
/// still under the rest.
///
/// On the first open it builds in with Motion 1 · Launch → Welcome, once,
/// when the launch cover says so (`WelcomeIntroSignal`).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    value: 1,
  );
  late final WelcomeIntroSignal _signal;
  bool _looked = false;

  /// Motion 1 while it plays; null at rest.
  WelcomeIntro? _intro;

  @override
  void initState() {
    super.initState();
    _signal = ref.read(welcomeIntroSignalProvider)..addListener(_maybePlay);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_looked) return;
    _looked = true;
    _maybePlay();
  }

  void _maybePlay() {
    if (!mounted || !_signal.take()) return;
    final crossfade = ReduceMotion.isOn(context);
    _motion.duration = WelcomeIntro.length(crossfade: crossfade);
    setState(() => _intro = WelcomeIntro(_motion, crossfade: crossfade));
    _motion.forward(from: 0).then((_) {
      if (mounted) setState(() => _intro = null);
    });
  }

  @override
  void dispose() {
    _signal.removeListener(_maybePlay);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeepLight(child: Builder(builder: _welcome));

  Widget _welcome(BuildContext context) {
    final c = context.colors;
    final intro = _intro;
    final moving = intro != null && !intro.crossfade ? intro : null;
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(child: _Brand(intro: moving)),
        ),
        if (moving == null)
          const WelcomeActions()
        else
          IntroRise(rise: moving.actions, child: const WelcomeActions()),
      ],
    );
    if (intro != null && intro.crossfade) {
      content = FadeTransition(opacity: intro.fade, child: content);
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemBars.onPlum,
      child: Scaffold(
        backgroundColor: c.plum,
        body: SafeArea(
          minimum: const EdgeInsets.only(bottom: AppSpacing.space4),
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space6,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: AppSizes.contentMax,
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mark, the wordmark and the line, `space-4` apart, in the middle.
///
/// The mark and the wordmark are the brand, not reading text: they keep
/// their size at every text size, and a screen reader hears the app's name
/// once. The line is at most 30 characters wide, and shrinks rather than
/// break a word.
///
/// Through Motion 1 the mark gathers, the name rises letter by letter, the
/// two lift from the middle of the screen, and the line rises in.
class _Brand extends StatelessWidget {
  const _Brand({required this.intro});

  /// Motion 1 while it moves; null at rest.
  final WelcomeIntro? intro;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final intro = this.intro;
    final style = AppTextStyles.wordmarkLg.copyWith(color: c.onPlum);
    Widget logo = Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        if (intro == null)
          CirclesMark(
            colors: MarkColors.onPlum(c),
            size: ComponentAmounts.welcomeMark,
          )
        else
          IntroMark(intro: intro, size: ComponentAmounts.welcomeMark),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: intro == null
              ? Text(
                  AppConfig.wordmark,
                  maxLines: 1,
                  textScaler: TextScaler.noScaling,
                  style: style,
                )
              : RisingLetters(
                  text: AppConfig.wordmark,
                  style: style,
                  rises: intro.letters,
                ),
        ),
      ],
    );
    if (intro != null) logo = IntroLift(lift: intro.lift, child: logo);
    Widget line = MaxCharacters(
      characters: ComponentAmounts.messageMaxCharacters,
      style: AppTextStyles.body,
      child: WidestWordFits(
        child: Text(
          AppLocalizations.of(context).welcomeLine,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: c.onPlumMuted),
        ),
      ),
    );
    if (intro != null) line = IntroRise(rise: intro.line, child: line);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space4,
        children: [
          Semantics(
            label: AppConfig.appName,
            header: true,
            excludeSemantics: true,
            child: logo,
          ),
          line,
        ],
      ),
    );
  }
}
