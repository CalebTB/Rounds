// The words a notification says when it is answered (act-1), word for word as
// the approved boards have them (V2Act… and V2ActDroid…, Caleb, Dec 25, 2026).
// The boards' examples: Game night, “Tacos tonight?”, Fri, Jan 8 · 7 PM.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';

import '../support/app_harness.dart' show strings;

const plan = 'Game night';
const question = 'Tacos tonight?';
const time = 'Fri, Jan 8 · 7 PM';
const app = AppConfig.appName;

void main() {
  void check(Map<String, String> words) {
    words.forEach((board, ours) => expect(ours, board));
  }

  test('the answers', () {
    check({
      'Going': strings.answerNoteGoing,
      'Maybe': strings.answerNoteMaybe,
      'Can’t': strings.answerNoteCant,
      'I’m in': strings.answerNoteImIn,
    });
  });

  test('what both phones say back', () {
    check({
      'Saving your answer…': strings.answerNoteSaving,
      'You’re going to Game night': strings.answerNoteGoingTitle(plan),
      'You’re a maybe for Game night': strings.answerNoteMaybeTitle(plan),
      'You can’t make Game night': strings.answerNoteCantTitle(plan),
      'You’re in': strings.answerNoteInTitle,
      'You’re out this time': strings.answerNoteOutTitle,
      'That didn’t go through': strings.answerNoteFailedTitle,
      'Your answer to Game night wasn’t saved. Tap to answer in Rounds.':
          strings.answerNoteFailedPlanBody(plan, app),
      'Your answer to “Tacos tonight?” wasn’t saved. Tap to answer in crew '
          'chat.': strings.answerNoteFailedHeadcountBody(
        question,
      ),
      'Your answer wasn’t saved.': strings.answerNoteNotSaved,
      'Game night was cancelled': strings.answerNoteCancelledTitle(plan),
      'Game night is over': strings.answerNotePastTitle(plan),
      'That one’s closed': strings.answerNoteClosedTitle,
      '“Tacos tonight?” isn’t taking answers anymore, so yours wasn’t saved.':
          strings.answerNoteClosedBody(question),
      '“Tacos tonight?” is an event now': strings.answerNoteNowEventTitle(
        question,
      ),
      'Couldn’t find that event': strings.answerNoteGoneTitle,
      'It may be for a group you’re not in any more.':
          strings.answerNoteGoneBody,
      'This was for another account': strings.answerNoteOtherAccountTitle,
    });
  });

  test('what only the opened iPhone notification says', () {
    check({
      'now': strings.answerNoteIphoneNow,
      'Press another to change it.': strings.answerNoteIphoneChange,
      'Fri, Jan 8 · 7 PM. Press another to change it.': strings
          .answerNoteIphoneSavedPlanBody(time),
      '“Tacos tonight?” Press another to change it.': strings
          .answerNoteIphoneSavedHeadcountBody(question),
      'Your answer wasn’t saved. Check your signal and press it again.':
          strings.answerNoteIphoneFailedBody,
      'You’re signed out': strings.answerNoteIphoneSignedOutTitle,
      'Your answer wasn’t saved. Sign in to answer Game night.': strings
          .answerNoteIphoneSignedOutPlanBody(plan),
      'Your answer wasn’t saved. Sign in to answer “Tacos tonight?”.': strings
          .answerNoteIphoneSignedOutHeadcountBody(question),
      'Open Rounds': strings.answerNoteIphoneOpenApp(app),
      'Your answer wasn’t saved. You can answer the event instead.':
          strings.answerNoteIphoneNowEventBody,
      'See the event': strings.answerNoteIphoneSeeEvent,
      'Notification from Rounds, open': strings.answerNoteIphoneOpenLabel(app),
      'Answers': strings.answerNoteIphoneAnswersLabel,
    });
  });

  test('what only the Android notification says', () {
    check({
      'Tap to change it.': strings.answerNoteAndroidChange,
      'Fri, Jan 8 · 7 PM. Tap to change it.': strings
          .answerNoteAndroidSavedPlanBody(time),
      '“Tacos tonight?” Tap to see who else is.': strings
          .answerNoteAndroidInBody(question),
      '“Tacos tonight?” Tap to change it.': strings.answerNoteAndroidOutBody(
        question,
      ),
      'You’re signed out of Rounds. Tap to sign in and answer Game night.':
          strings.answerNoteAndroidSignedOutPlanBody(app, plan),
      'You’re signed out of Rounds. Tap to sign in and answer “Tacos '
          'tonight?”.': strings.answerNoteAndroidSignedOutHeadcountBody(
        app,
        question,
      ),
      'Your answer wasn’t saved. Tap to answer the event.':
          strings.answerNoteAndroidNowEventBody,
    });
  });
}
