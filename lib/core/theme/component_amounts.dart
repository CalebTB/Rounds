import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The proportions and counts the component boards draw with, where no
/// token names them.
///
/// Hand-written, each named once with the board it comes from.
abstract final class ComponentAmounts {
  /// The switch knob sits this far inside its track on every side (Switch
  /// README, "an on-plum circle 4px smaller than the track"). This is the
  /// knob's shape, not a stroke.
  static const double switchKnobInset = 2;

  /// A disabled switch shows at this opacity (Switch README, "Disabled:
  /// half opacity").
  static const double switchDisabledOpacity = 0.5;

  /// A control already drawn in `text-subtle`, such as a row's ×, shows at
  /// this opacity while it can't be tapped: the switch's half opacity, the
  /// one disabled dim the component boards name.
  static const double subtleDisabledOpacity = switchDisabledOpacity;

  /// A sheet is as tall as its content, up to this share of the screen
  /// (Sheet README, "up to nine tenths of the screen").
  static const double sheetMaxShare = 0.9;

  /// The empty and error states' message line is at most this many
  /// characters wide (EmptyState README, "at most about 30 characters
  /// wide"; EmptyState and ErrorState previews, `max-width: 30ch`).
  static const int messageMaxCharacters = 30;

  /// The skeleton's title blocks, as shares of the text column, row by row
  /// (Loading preview, `.r-sk.a` 58% and `.r-sk.d` 44%)…
  static const List<double> skeletonTitleWidths = [0.58, 0.44];

  /// …and its second-line blocks (`.r-sk.b` 36% and `.r-sk.e` 52%).
  static const List<double> skeletonDetailWidths = [0.36, 0.52];

  /// A step dot, and the gap between dots (MvpProfile and MvpGroup,
  /// `calc(var(--space-1) * 1.5)`). The current step is a `space-6` pill.
  static const double stepDot = AppSpacing.space1 * 1.5;

  /// The gap between the mark and the wordmark in the brand lockup
  /// (MvpHome and MvpSysSignedOut, `calc(var(--space-1) * 1.5)`).
  static const double brandGap = AppSpacing.space1 * 1.5;

  /// The iPhone wheels (month, date and time) show up to this many rows at
  /// once (the phone's own wheel shows five); fewer when a small phone at
  /// a large text size has no room for them.
  static const int wheelRows = 5;

  /// The date and time wheels' text grows with the phone's text size up to
  /// this much and no further, as iPhone's own wheels stop growing (Sprint
  /// 1, decision 31). It is iPhone's largest text size before the
  /// accessibility sizes, xxxLarge: body text at 23 pt against the default
  /// 17. Past it, at about 3.1x, three columns can't sit side by side on
  /// the smallest phone: "September" alone would be wider than the screen.
  /// The fields the wheels fill in still grow with the text.
  static const double wheelTextScaleMax = 23 / 17;

  /// The event day wheel offers this year and this many years after it.
  /// No board draws the wheel. A friend group plans a year or two ahead at
  /// most, and a short year column is a short turn; Android's own date
  /// picker stops at the same last day.
  static const int eventYearsAhead = 5;

  /// An open iPhone wheel takes at most this share of the screen's height.
  /// It takes the keyboard's place, and iPhone's keyboard with its bar is
  /// about 260 pt of the smallest phone's 568, under half. The form keeps
  /// the rest, enough for the birthday's three fields above the wheel at
  /// 2x text on the smallest phone; past it the wheel shows fewer rows.
  static const double wheelMaxShare = 0.5;

  /// Android's own date picker for an event grows its text to this much
  /// and no further (Sprint 2, decision 21), below the wheels' cap.
  /// Material gives the calendar's month 120 pt between its arrows on the
  /// smallest phone, and "December 2026", which has no break in it, is
  /// 145 pt at the wheels' cap: at 1.1x it is 118 pt, and holds. Android's
  /// time picker keeps `wheelTextScaleMax`.
  static const double androidDatePickerTextScaleMax = 1.1;

  /// The shares of the width Month, Day and Year take side by side
  /// (MvpProfile, `grid-template-columns: 2fr 1fr 1.4fr`).
  static const List<double> birthdayColumns = [2, 1, 1.4];

  /// A row's trailing part (a chip, a small button) sits beside its words
  /// while it takes at most this share of the width they share, and goes
  /// under them past it. No board draws a row that full: at the largest
  /// text on a small phone, iPhone's own rows move the control under the
  /// words, and half leaves the words at least as much room as it.
  static const double rowEndMaxShare = 0.5;

  /// The same share on a balance's row (MvpMoney, MvpHome), whose end holds
  /// two things, the amount and its button. A half was just too little for
  /// "$12" beside "Nudged", so a nudge sent both under the name; two thirds
  /// keeps them at the end on every phone from 360 wide, cents and all.
  static const double balanceEndMaxShare = 2 / 3;

  /// The largest text size before iPhone's accessibility sizes (xxxLarge,
  /// 23pt body text for 17). Past it a row's control goes under its words
  /// early, as iPhone's own rows do.
  static const double ordinaryTextMaxScale = 23 / 17;

  /// A toast's action sits beside its message while it takes at most this
  /// share of the width it shares with the message, and goes under the
  /// message past it, as at large text sizes. A third of that width is
  /// about a quarter of the whole toast, where Flutter's SnackBar moves its
  /// action (`actionOverflowThreshold`).
  static const double toastActionMaxShare = 1 / 3;

  /// A setup step's pinned main button takes at most this share of the
  /// room it shares with what scrolls above it; past that it goes after
  /// the content and scrolls with it. The boards pin it at the default
  /// text size; at the largest text on a small phone, or with the keyboard
  /// up, a button that tall would leave the fields no room.
  static const double pinnedActionMaxShare = 0.75;

  /// Apple's button title is this share of its button's height: Sign in
  /// with Apple's guidelines keep the system's proportions for any custom
  /// button (Sprint 13).
  static const double appleTitleShare = 0.43;

  /// A large sign-in button beside Apple's takes Apple's title size, so the
  /// two read alike (Sprint 13, decision 15): 43% of `button-lg`.
  static const double appleTitleSize = AppSizes.buttonLg * appleTitleShare;

  /// A choice's segment, such as Going, is at least this tall inside its
  /// track (MvpEvent and Motion 5, `min-height: calc(var(--button-md) -
  /// var(--space-1))`): past the SegmentedControl README's 34, and with
  /// the track's `space-1` padding the whole control is past `tap-min`.
  static const double choiceSegmentMin = AppSizes.buttonMd - AppSpacing.space1;

  /// A choice's segment inside an event card on Home (MvpHome and Motion
  /// 5's Home card, `min-height: calc(var(--button-sm) + var(--space-1))`):
  /// with the track's `space-1` padding the whole control is `tap-min`.
  static const double cardChoiceSegmentMin =
      AppSizes.buttonSm + AppSpacing.space1;

  /// A view switch's track holds its thumb this far in (KitControls and
  /// MvpCreateRepeatsCustom, `padding: 3px`).
  static const double viewSwitchInset = 3;

  /// A view switch's segment: "at least 34px tall inside the track"
  /// (SegmentedControl README; MvpCreateRepeatsCustom,
  /// `calc(var(--button-sm) + 2px)`).
  static const double viewSwitchSegmentMin = AppSizes.buttonSm + 2;

  /// The check before a picked answer's words where a choice draws one, as
  /// Secret Santa's "Are you in?" does (MvpSantaIn, `width="14"`). The
  /// icon tokens stop at `icon-sm`, 18.
  static const double choiceTickIcon = 14;

  /// A date tile's label is this many letters long: "THU", "NOV" (DateTile
  /// README, "Uppercase, three letters"), so a region whose short month is
  /// longer, such as the UK's "Sept", still reads "SEP".
  static const int dateTileLabelLetters = 3;

  /// Home's Up next card on its way: its three lines' blocks, Up next, the
  /// title and the time and place, as shares of the words' width
  /// (MvpHomeLoading, `width: 30%`, `62%` and `48%`)…
  static const List<double> upNextSkeletonLineWidths = [0.30, 0.62, 0.48];

  /// …and under them who is going and your answer's chip, as shares of the
  /// card's inside (`width: 34%` and `22%`).
  static const double upNextSkeletonGoingWidth = 0.34;
  static const double upNextSkeletonChipWidth = 0.22;

  /// Home's Up next draws at most this many faces of those going, and no
  /// "+N" circle: the count beside them says how many (MvpHome, three faces
  /// and "8 going"). The board wins over the Avatar README's four and "+N"
  /// here.
  static const int upNextFaces = 3;

  /// The link icon before a link tile's site, and the cross on its remove
  /// badge, in points (MvpSantaIn, `width="14"` and `width="12"`). The
  /// icon tokens stop at `icon-sm`, 18, which would fill the `avatar-xs`
  /// badge.
  static const double tileSiteIcon = 14;
  static const double tileRemoveIcon = 12;

  /// A person tile keeps its two-per-row place while its name has at
  /// least this many times its text size of room, about three letters,
  /// and ends in "…" past that, as MvpSantaPair's names do
  /// (`text-overflow: ellipsis`). With less, as at 2x text on the smallest
  /// phone, each tile takes a row of its own (`AppTileGrid`). At the
  /// default size on the smallest phone the name has about 50 pt, a little
  /// over 2.5 times 17.
  static const double personTileNameRoom = 2.5;

  /// A sign-in code has this many digits, one box each (MvpCode, six
  /// boxes; screen build notes, set 1, "the 6-digit code"; Sprint 4,
  /// decision 7).
  static const int codeDigits = 6;

  /// The alert before a wrong code's line, in points (MvpCodeWrong and
  /// Motion 4, `width="14"`). The icon tokens stop at `icon-sm`, 18.
  static const double codeAlertIcon = 14;

  /// The check in the mint circle before a right code's line, in points
  /// (Motion 4, `width="12"`). With `space-1` around it the circle is
  /// Motion 4's `space-5`.
  static const double codeTickIcon = 12;

  /// The room the line under the code boxes keeps, so the buttons below
  /// don't move as it changes from the hint to "Checking" to an error
  /// (Motion 4, `min-height: calc(var(--space-8) + var(--space-1))`). The
  /// line grows past it at large text sizes.
  static const double codeLineMin = AppSpacing.space8 + AppSpacing.space1;

  /// The mark on Welcome, in points (MvpWelcome, `width="168"`). The size
  /// tokens stop at `avatar-lg`, 64. It is the brand, not reading text, so
  /// it keeps its size at every text size, as the wordmark does.
  static const double welcomeMark = 168;

  /// The coral New dot on a face in the bell's list (MvpInbox,
  /// `calc(var(--space-2) + 2px)`).
  static const double inboxNewDot = AppSpacing.space2 + 2;

  /// The coral dot on the bell in Home's top bar (MvpHome,
  /// `calc(var(--space-2) + 1px)`). The tab bar's dot stays `space-2`.
  static const double bellDot = AppSpacing.space2 + 1;

  /// The camera inside the owner's badge on the group mark, in points
  /// (MvpManage, the badge's `width="16"`). The icon tokens start at
  /// `icon-sm`, 18.
  static const double cameraBadgeIcon = 16;

  /// The `bg` ring round that badge, which sets it clear of the photo
  /// (MvpManage, `box-shadow: 0 0 0 3px var(--bg)`). The other rings are
  /// `Hairlines.ring`, 2.
  static const double cameraBadgeRing = 3;

  /// The side padding of the event page's coral count of new chat
  /// messages (MvpEvent, `padding: 0 calc(var(--space-1) * 1.5)`), Sprint 9.
  static const double chatCountInset = AppSpacing.space1 * 1.5;

  /// A chat bubble, with its name line or time, is at most this share of
  /// the thread's width (MvpChat, `max-width: 76%`).
  static const double chatBubbleMaxShare = 0.76;

  /// The clock before chat's notice and the bell-off before its Muted
  /// pill, in points (MvpChat and MvpChatMuted, `width="14"`). The icon
  /// tokens start at `icon-sm`, 18.
  static const double chatNoticeIcon = 14;

  /// The clock before "Waiting to send" and the alert before "Not sent.
  /// Tap to retry.", in points (MvpChatOffline and MvpChatFailed,
  /// `width="12"`).
  static const double chatStatusIcon = 12;

  /// The flag in a reported message's place, in points (MvpChatReported,
  /// `width="16"`).
  static const double chatReportedIcon = 16;

  /// The arrow on chat's Send button, in points (MvpChat, `width="20"`),
  /// between `icon-sm` and `icon-md`.
  static const double chatSendIcon = 20;

  /// The quote mark on the banner over a form filled in from a chat
  /// message, in points (V2ExpenseFromChat, `width="20"`; Chat piece 4).
  static const double fromMessageIcon = 20;

  /// Chat's message box grows with what is typed to this many lines, then
  /// scrolls ("a few lines"; no board draws a long draft)…
  static const int chatBoxMaxLines = 5;

  /// …and never past this share of the room the chat has, so at the
  /// largest text with the keyboard up the thread keeps room above it.
  static const double chatBoxMaxShare = 1 / 3;

  /// Chat's offline banner and notice, under its top bar, take at most this
  /// share of its room, and scroll past it, as they would at the largest
  /// text on a small phone, so the thread keeps room between them and the
  /// box.
  static const double chatNoticesMaxShare = 1 / 3;

  /// Between Add expense's amount and its caret while it is typed (Motion
  /// 16, `gap: calc(var(--space-1) * 0.5)`).
  static const double amountCaretGap = AppSpacing.space1 * 0.5;
}
