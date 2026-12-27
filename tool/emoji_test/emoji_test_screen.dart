import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_bubble.dart';
import 'package:rounds/features/chat/chat_reaction.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';

import 'android_picker.dart';
import 'emoji_test_channel.dart';
import 'emoji_test_log.dart';
import 'one_emoji.dart';

/// One way of opening the keyboard or drawing the picker.
typedef _Way = ({String id, String name, String what});

const List<_Way> _iphoneWays = [
  (
    id: 'recipe',
    name: 'Way 1',
    what: 'A hidden text field that asks for the emoji keyboard.',
  ),
  (
    id: 'mode',
    name: 'Way 2',
    what: 'The same, without naming the field. Only if Way 1 fails.',
  ),
  (
    id: 'type',
    name: 'Way 3',
    what: 'A keyboard type Apple does not list. Only if 1 and 2 fail.',
  ),
];

const List<_Way> _androidWays = [
  (id: 'texture', name: 'Way 1', what: 'Flutter draws the picker.'),
  (id: 'hybrid', name: 'Way 2', what: 'Android draws the picker itself.'),
];

/// How tall the boards draw the keyboard and the picker (V2EmojiPick,
/// V2EmojiPickDroid, `height: 336px`).
const double _pickerHeight = 336;

/// The emoji test's one screen (limits-1 Part T): a held message with the
/// hold menu's row over it, as V2EmojiPick and V2EmojiPickDroid draw it,
/// and under it everything the phone said, to copy back into the thread.
///
/// The last spot in the row opens the phone's own emoji keyboard on
/// iPhone and Google's picker on Android. Each thing they give is checked
/// against the server's rule for one emoji and written down with its code
/// points and its timing. On iPhone the message sits on the keyboard, so
/// whether it rises with it is plain to see.
class EmojiTestScreen extends StatefulWidget {
  const EmojiTestScreen({super.key, required this.mode, required this.onMode});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onMode;

  @override
  State<EmojiTestScreen> createState() => _EmojiTestScreenState();
}

class _EmojiTestScreenState extends State<EmojiTestScreen> {
  final EmojiTestChannel _phone = EmojiTestChannel();
  final EmojiTestLog _log = EmojiTestLog();
  final Stopwatch _sinceAsk = Stopwatch();

  final bool _iphone = defaultTargetPlatform == TargetPlatform.iOS;
  late final List<_Way> _ways = _iphone ? _iphoneWays : _androidWays;
  late String _way = _ways.first.id;

  Map<String, Object?> _info = const {};
  bool _open = false;
  bool _copied = false;

  /// The emoji on the message, and whether the last thing typed was not
  /// one (V2EmojiLetters).
  String? _reaction;
  bool _letter = false;
  int? _lastTextMs;

  /// The keyboard's height as the iPhone announced it, and when Flutter's
  /// own measure of it first moved and when it got there.
  double? _keyboardHeight;
  bool _insetMoved = false;
  bool _insetFull = false;

  @override
  void initState() {
    super.initState();
    _phone.onEvent = _heard;
    // For a first look on a simulator, where nothing can tap: with
    // --dart-define=EMOJI_TEST_AUTO=true the last spot is tapped two
    // seconds in and the keyboard closed four seconds later, so one
    // picture shows what opened and the next shows what was written.
    if (const bool.fromEnvironment('EMOJI_TEST_AUTO')) {
      Future<void>.delayed(const Duration(seconds: 2), () {
        if (mounted) _ask();
      });
      Future<void>.delayed(const Duration(seconds: 6), () {
        if (mounted) _close();
      });
    }
    _phone.info().then(
      (info) {
        if (mounted) setState(() => _info = info);
      },
      onError: (Object error) {
        _note('The phone\'s side of the test did not answer', detail: '$error');
      },
    );
  }

  @override
  void dispose() {
    _phone.onEvent = null;
    super.dispose();
  }

  void _note(String title, {String detail = '', int? ms, bool? good}) {
    if (!mounted) return;
    setState(
      () => _log.add(
        EmojiTestLine(
          ms: ms ?? _sinceAsk.elapsedMilliseconds,
          title: title,
          detail: detail,
          good: good,
        ),
      ),
    );
  }

  void _ask() {
    _sinceAsk
      ..reset()
      ..start();
    setState(() {
      _open = true;
      _letter = false;
      _lastTextMs = null;
      _keyboardHeight = null;
      _insetMoved = false;
      _insetFull = false;
    });
    final way = _ways.firstWhere((way) => way.id == _way);
    _note('Asked, ${way.name}: ${way.what}', ms: 0);
    if (_iphone) {
      _phone.open(_way).catchError((Object error) {
        _note('The keyboard could not be asked for', detail: '$error');
      });
    }
  }

  void _close() {
    if (!_open) return;
    setState(() => _open = false);
    if (_iphone) _phone.close().catchError((Object _) {});
  }

  void _heard(String name, Map<String, Object?> said) {
    final at = said['ms'];
    final ms = at is int ? at : _sinceAsk.elapsedMilliseconds;
    switch (name) {
      case 'opened':
        final keyboards = said['keyboards'];
        // What the phone calls the keyboard in use was wrong on the
        // simulator (en-US with the emoji keyboard plainly up), so it is
        // written down as the phone's word, not as what opened.
        _note(
          said['became'] == true
              ? 'The keyboard was asked for and came'
              : 'The keyboard would not open',
          detail:
              'Asked for: ${said['wanted']}. Turned on in Settings: '
              '${keyboards is List ? keyboards.join(', ') : '?'}. '
              'The phone names the one in use as ${said['showing']}, which '
              'can be wrong: go by what is on screen.',
          ms: ms,
        );
      case 'keyboard':
        final height = said['height'];
        final tall = height is num ? height.toDouble() : 0.0;
        final what = '${said['what']}';
        if (what == 'willShow' || what == 'willChangeFrame') {
          if (tall != _keyboardHeight) {
            _keyboardHeight = tall;
            _insetFull = false;
          }
        }
        _note(
          'Keyboard $what: ${tall.round()} pt tall, '
          'moving for ${said['duration']} ms',
          ms: ms,
        );
      case 'mode':
        _note(
          'The phone says the keyboard in use is now: ${said['showing']} '
          '(can be wrong)',
          ms: ms,
        );
      case 'picker':
        _note('The picker was drawn ${said['ms']} ms after it was made');
      case 'return':
        _note('Return pressed: nothing sent', ms: ms);
      case 'text':
        _onText('${said['text'] ?? ''}', said, ms);
    }
  }

  /// One thing the keyboard or the picker gave.
  void _onText(String text, Map<String, Object?> said, int ms) {
    final one = isOneEmoji(text);
    final last = _lastTextMs;
    _lastTextMs = ms;
    final seen = text.characters.length;
    final detail = [
      codePointsOf(text),
      '${text.runes.length} code points',
      'Flutter counts $seen character${seen == 1 ? '' : 's'}',
      if (said['variants'] is int && said['variants'] != 0)
        '${said['variants']} looks to choose from',
      if (last != null && ms - last < 80)
        'ONLY ${ms - last} ms after the one before: one tap may have '
            'sent two',
    ].join(' · ');
    if (!mounted) return;
    setState(() {
      _log.add(
        EmojiTestLine(
          ms: ms,
          title: one
              ? '$text  one emoji: it would be sent'
              : '“$text”  not one emoji: nothing would be sent',
          detail: detail,
          good: one,
        ),
      );
      if (one) {
        _reaction = text;
        _letter = false;
      } else {
        _letter = true;
      }
    });
  }

  /// Flutter's own measure of the keyboard, read on every frame it
  /// changes: when it first moved, and when it reached the height the
  /// iPhone announced.
  void _watchInset(double inset) {
    if (!_iphone || !_open) return;
    final ms = _sinceAsk.elapsedMilliseconds;
    if (inset > 0 && !_insetMoved) {
      _insetMoved = true;
      _afterFrame(() => _note('Flutter saw the keyboard start up', ms: ms));
    }
    final full = _keyboardHeight;
    if (full != null && full > 0 && !_insetFull && (inset - full).abs() < 1) {
      _insetFull = true;
      _afterFrame(
        () => _note(
          'Flutter had the keyboard\'s full height, ${full.round()} pt',
          ms: ms,
        ),
      );
    }
  }

  void _afterFrame(VoidCallback then) =>
      WidgetsBinding.instance.addPostFrameCallback((_) => then());

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _log.report(phone: _info)));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final safe = MediaQuery.paddingOf(context).bottom;
    _watchInset(inset);
    return Scaffold(
      // The message sits on the keyboard itself, by Flutter's measure of
      // it: the screen is not resized for it.
      resizeToAvoidBottomInset: false,
      backgroundColor: c.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(child: _page(c)),
          if (_open)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: ChatReactionAmounts.holdBlur,
                    sigmaY: ChatReactionAmounts.holdBlur,
                  ),
                  child: ColoredBox(color: c.scrim),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _held(c, inset: inset, safe: safe),
          ),
        ],
      ),
    );
  }

  /// The choices at the top and everything the phone said, newest first.
  Widget _page(AppColors c) {
    final muted = AppTextStyles.footnote.copyWith(color: c.textMuted);
    final way = _ways.firstWhere((way) => way.id == _way);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Text(
            'Emoji test · ${_iphone ? 'iPhone' : 'Android'}',
            style: AppTextStyles.title2.copyWith(color: c.text),
          ),
          Text(
            '${_info['phone'] ?? ''} ${_info['system'] ?? ''}'.trim(),
            style: muted,
          ),
          Wrap(
            spacing: AppSpacing.space2,
            runSpacing: AppSpacing.space2,
            children: [
              for (final each in _ways)
                _Choice(
                  each.name,
                  picked: each.id == _way,
                  onTap: () {
                    _close();
                    setState(() => _way = each.id);
                  },
                ),
              for (final (mode, name) in const [
                (ThemeMode.system, 'Phone'),
                (ThemeMode.light, 'Light'),
                (ThemeMode.dark, 'Dark'),
              ])
                _Choice(
                  name,
                  picked: widget.mode == mode,
                  onTap: () => widget.onMode(mode),
                ),
              _Choice(_copied ? 'Copied' : 'Copy results', onTap: _copy),
              _Choice(
                'Clear',
                onTap: () => setState(() {
                  _log.clear();
                  _reaction = null;
                  _letter = false;
                  _copied = false;
                }),
              ),
            ],
          ),
          Text(way.what, style: muted),
          Expanded(
            child: _log.lines.isEmpty
                ? Text(
                    'Tap the last spot in the row below. What the phone '
                    'does is written here.',
                    style: AppTextStyles.body.copyWith(color: c.textMuted),
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: AppSizes.tapMin * 4),
                    children: [
                      for (final line in _log.lines.reversed) _LineRow(line),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// The row, the message and what it got, sitting on the keyboard or
  /// over the picker.
  Widget _held(AppColors c, {required double inset, required double safe}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.space2,
            children: [
              _row(c),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpacing.space2,
                children: [
                  const AppAvatar(name: 'Jo', color: AvatarColor.mint),
                  Flexible(
                    child: ChatBubble(
                      body: 'I’ll bring the pie.',
                      own: false,
                      tail: true,
                      lifted: _open,
                    ),
                  ),
                ],
              ),
              if (_reaction case final reaction?) _badge(c, reaction),
              if (_letter)
                _pill(
                  c,
                  c.surface,
                  Text(
                    'That’s a letter. Tap ☺ on your keyboard for emoji.',
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ),
            ],
          ),
        ),
        if (!_iphone && _open)
          SizedBox(
            height: _pickerHeight + safe,
            child: ColoredBox(
              color: c.surface,
              child: Padding(
                padding: EdgeInsets.only(bottom: safe),
                child: EmojiTestPicker(
                  hybrid: _way == 'hybrid',
                  dark: Theme.of(context).brightness == Brightness.dark,
                  ground: c.surface,
                ),
              ),
            ),
          )
        else
          SizedBox(height: math.max(inset, safe)),
      ],
    );
  }

  /// The six reactions and the seventh spot (V2ReactMore).
  Widget _row(AppColors c) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppRadii.radiusPill),
        ),
        boxShadow: context.shadows.shadowFloat,
      ),
      child: Padding(
        padding: const EdgeInsets.all(ChatReactionAmounts.rowInset),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: ChatReactionAmounts.rowInset,
          children: [
            for (final reaction in ChatReaction.values)
              SizedBox.square(
                dimension: AppSizes.tapMin,
                child: Center(
                  child: ChatReactionArt(
                    reaction,
                    size: ChatReactionAmounts.holdArt,
                  ),
                ),
              ),
            Pressable(
              onTap: _open ? _close : _ask,
              semanticLabel: 'React with another emoji',
              child: SizedBox.square(
                dimension: AppSizes.tapMin,
                child: Center(child: _spot(c)),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// The seventh spot: a smiley's place closed, a ring with a caret while
  /// picking (V2EmojiPick), your emoji lit once you have one
  /// (V2EmojiYours).
  Widget _spot(AppColors c) {
    final reaction = _reaction;
    if (_open) {
      return SizedBox.square(
        dimension: AppSizes.iconButton,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.text, width: 2),
          ),
          child: Center(
            child: SizedBox(
              width: 2,
              height: 18,
              child: ColoredBox(color: c.text),
            ),
          ),
        ),
      );
    }
    return SizedBox.square(
      dimension: reaction == null ? AppSizes.iconButton : AppSizes.tapMin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: reaction == null ? c.fill : c.lavender,
        ),
        child: Center(
          child: reaction == null
              ? AppIcon(AppIcons.plus, color: c.text)
              : Text(
                  reaction,
                  style: const TextStyle(
                    fontSize: ChatReactionAmounts.holdArt * 0.86,
                    height: 1,
                  ),
                ),
        ),
      ),
    );
  }

  /// Your emoji under the message, as a badge draws it (V2EmojiReacted).
  Widget _badge(AppColors c, String reaction) => _pill(
    c,
    c.lavender,
    Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        Text(
          reaction,
          style: const TextStyle(
            fontSize: ChatReactionAmounts.badgeArt * 0.86,
            height: 1,
          ),
        ),
        Text('1', style: AppTextStyles.captionStrong.copyWith(color: c.text)),
      ],
    ),
  );

  Widget _pill(AppColors c, Color ground, Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: ground,
      borderRadius: const BorderRadius.all(
        Radius.circular(AppRadii.radiusPill),
      ),
      boxShadow: context.shadows.shadowFloat,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space3,
        vertical: AppSpacing.space1,
      ),
      child: child,
    ),
  );
}

/// One choice at the top of the test: a pill, plum when picked.
class _Choice extends StatelessWidget {
  const _Choice(this.name, {required this.onTap, this.picked = false});

  final String name;
  final VoidCallback onTap;
  final bool picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: picked ? c.plum : c.fill,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusPill),
          ),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.chipMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
            child: Center(
              widthFactor: 1,
              child: Text(
                name,
                style: AppTextStyles.label.copyWith(
                  color: picked ? c.onPlum : c.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of what the phone said.
class _LineRow extends StatelessWidget {
  const _LineRow(this.line);

  final EmojiTestLine line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ink = switch (line.good) {
      true => c.mintInk,
      false => c.danger,
      null => c.text,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '+${line.ms} ms  ${line.title}',
            style: AppTextStyles.callout.copyWith(color: ink),
          ),
          if (line.detail.isNotEmpty)
            Text(
              line.detail,
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
        ],
      ),
    );
  }
}
