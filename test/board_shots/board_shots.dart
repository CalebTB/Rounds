// Every board the app has built and has goldens for, sprint by sprint.
// docs/built-boards.json lists the same boards; scripts/check_board_shots.py
// checks the two agree, and that each board has its pictures.
import 'bday_1_shots.dart';
import 'bday_2_shots.dart';
import 'bday_3_shots.dart';
import 'board_shot.dart';
import 'chat_1_reactions_shots.dart';
import 'chat_1_replies_shots.dart';
import 'chat_2_crew_shots.dart';
import 'chat_2_headcount_shots.dart';
import 'chat_2_poll_shots.dart';
import 'chat_4_forms_shots.dart';
import 'chat_4_plan_shots.dart';
import 'chat_5_cards_shots.dart';
import 'chat_6_suggest_shots.dart';
import 'chat_6_waiting_shots.dart';
import 'limits_1_emoji_shots.dart';
import 'limits_1_screens_shots.dart';
import 'money_1_cost_shots.dart';
import 'money_1_split_shots.dart';
import 'nudges_1_who_shots.dart';
import 'nudges_1_auto_shots.dart';
import 'photos_1_album_shots.dart';
import 'photos_1_event_shots.dart';
import 'photos_1_viewer_shots.dart';
import 'photos_2_ask_shots.dart';
import 'photos_2_collage_shots.dart';
import 'photos_2_cover_shots.dart';
import 'photos_2_cover_tabs_shots.dart';
import 'plus_1_leaving_shots.dart';
import 'plus_2_app_icons_shots.dart';
import 'plus_2_nudge_voice_shots.dart';
import 'plus_3_split_shots.dart';
import 'search_1_shots.dart';
import 'sprint_01_crew_shots.dart';
import 'sprint_02_events_shots.dart';
import 'sprint_02_home_shots.dart';
import 'sprint_03_santa_shots.dart';
import 'sprint_04_sign_in_shots.dart';
import 'sprint_05_events_shots.dart';
import 'sprint_06_inbox_shots.dart';
import 'sprint_07_poll_shots.dart';
import 'sprint_08_crew_shots.dart';
import 'sprint_09_chat_shots.dart';
import 'sprint_10_money_shots.dart';
import 'sprint_11_you_shots.dart';
import 'sprint_12_bring_shots.dart';
import 'sprint_13_invite_shots.dart';
import 'sprint_15_release_shots.dart';
import 'sprint_16_circles_shots.dart';
import 'sprint_16_home_shots.dart';
import 'sprint_16_santa_shots.dart';
import 'sprint_16_tabs_shots.dart';
import 'sprint_17_one_off_shots.dart';
import 'themes_1_shots.dart';
import 'tour_1_shots.dart';
import 'whats_new_1_shots.dart';

final List<BoardShot> boardShots = [
  ...sprint01Shots,
  ...sprint02HomeShots,
  ...sprint02EventsShots,
  ...sprint03Shots,
  ...sprint04Shots,
  ...sprint05EventsShots,
  ...sprint06InboxShots,
  ...sprint07PollShots,
  ...sprint08CrewShots,
  ...sprint09ChatShots,
  ...sprint10MoneyShots,
  ...sprint11YouShots,
  ...sprint12BringShots,
  ...sprint13Shots,
  ...sprint15Shots,
  ...sprint16HomeShots,
  ...sprint16TabsShots,
  ...sprint16CirclesShots,
  ...sprint16SantaShots,
  ...sprint17Shots,
  ...chat1ReactionsShots,
  ...chat1RepliesShots,
  ...chat2CrewShots,
  ...chat2HeadcountShots,
  ...chat2PollShots,
  ...chat4FormsShots,
  ...chat4PlanShots,
  ...chat5CardsShots,
  ...chat6SuggestShots,
  ...chat6WaitingShots,
  ...money1CostShots,
  ...money1SplitShots,
  ...nudges1WhoShots,
  ...nudges1AutoShots,
  ...whatsNew1Shots,
  ...tour1Shots,
  ...bday1Shots,
  ...bday2Shots,
  ...bday3Shots,
  ...photos1EventShots,
  ...photos1ViewerShots,
  ...photos1AlbumShots,
  ...plus2AppIconsShots,
  ...plus2NudgeVoiceShots,
  ...limits1EmojiShots,
  ...limits1ScreensShots,
  ...search1Shots,
  ...photos2AskShots,
  ...photos2CollageShots,
  ...photos2CoverShots,
  ...photos2CoverTabsShots,
  ...themes1Shots,
  ...plus1LeavingShots,
  ...plus3SplitShots,
];
