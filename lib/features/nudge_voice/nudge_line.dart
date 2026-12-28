import '../../l10n/generated/app_localizations.dart';
import 'nudge_voice.dart';

/// Every sentence a nudge can be (V2NudgeVoiceWords), one for each body
/// `send-push` writes (`nudge_words.ts`).
enum NudgeLine {
  /// The host asks you to answer an event (`rsvp_nudge`).
  reply,

  /// To vote on their date poll (`poll_nudge`).
  vote,

  /// To answer their Secret Santa (`santa_nudge`).
  santa,

  /// Someone you owe asks you to pay them back (`balance_nudge`).
  balance,

  // An `event_nudge` by the host.
  answer,
  payNote,
  pay,
  answerAndPay,
  payAndBring,

  // An `event_nudge` about the bring list alone, by the host or by Rounds:
  // it names no one.
  bringOne,
  bringTwo,
  bringMore,

  // An `event_nudge` by Rounds itself, which names no one.
  autoAnswer,
  autoPay,
  autoAnswerAndPay,
  autoPayAndBring,
}

/// What a nudge's sentence names. Each line uses only its own; the rest
/// may be left empty.
typedef NudgeNames = ({
  String name,
  String when,
  String amount,
  String note,
  String label,
  String label2,
});

/// The words of a nudge in each voice. They are the push's own strings
/// (`push*Body`), so the bell and the picker's samples always say what the
/// push says.
extension NudgeLineWords on AppLocalizations {
  String nudgeLine(NudgeLine line, NudgeVoice voice, NudgeNames names) {
    final (:name, when: day, :amount, :note, :label, :label2) = names;
    // The sentence in Standard, Playful and Dry.
    final (standard, playful, dry) = switch (line) {
      NudgeLine.reply => (
        pushRsvpNudgeBody(name, day),
        pushRsvpNudgeBodyPlayful(name, day),
        pushRsvpNudgeBodyDry(name, day),
      ),
      NudgeLine.vote => (
        pushPollNudgeBody(name),
        pushPollNudgeBodyPlayful(name),
        pushPollNudgeBodyDry(name),
      ),
      NudgeLine.santa => (
        pushSantaNudgeBody(name),
        pushSantaNudgeBodyPlayful(name),
        pushSantaNudgeBodyDry(name),
      ),
      NudgeLine.balance => (
        pushBalanceNudgeBody(name, amount),
        pushBalanceNudgeBodyPlayful(name, amount),
        pushBalanceNudgeBodyDry(name, amount),
      ),
      NudgeLine.answer => (
        pushNudgeAnswerBody(name),
        pushNudgeAnswerBodyPlayful(name),
        pushNudgeAnswerBodyDry(name),
      ),
      NudgeLine.payNote => (
        pushNudgePayNoteBody(name, note),
        pushNudgePayNoteBodyPlayful(name, note),
        pushNudgePayNoteBodyDry(note),
      ),
      NudgeLine.pay => (
        pushNudgePayBody(name),
        pushNudgePayBodyPlayful(name),
        pushNudgePayBodyDry,
      ),
      NudgeLine.answerAndPay => (
        pushNudgeAnswerAndPayBody(name),
        pushNudgeAnswerAndPayBodyPlayful(name),
        pushNudgeAnswerAndPayBodyDry(name),
      ),
      NudgeLine.payAndBring => (
        pushNudgePayAndBringBody(name),
        pushNudgePayAndBringBodyPlayful(name),
        pushNudgePayAndBringBodyDry,
      ),
      NudgeLine.bringOne => (
        pushNudgeBringOneBody(label),
        pushNudgeBringOneBodyPlayful(label),
        pushNudgeBringOneBodyDry(label),
      ),
      NudgeLine.bringTwo => (
        pushNudgeBringTwoBody(label, label2),
        pushNudgeBringTwoBodyPlayful(label, label2),
        pushNudgeBringTwoBodyDry(label, label2),
      ),
      NudgeLine.bringMore => (
        pushNudgeBringMoreBody(label, label2),
        pushNudgeBringMoreBodyPlayful(label, label2),
        pushNudgeBringMoreBodyDry(label, label2),
      ),
      NudgeLine.autoAnswer => (
        pushNudgeAutoAnswerBody,
        pushNudgeAutoAnswerBodyPlayful,
        pushNudgeAutoAnswerBodyDry,
      ),
      NudgeLine.autoPay => (
        pushNudgeAutoPayBody,
        pushNudgeAutoPayBodyPlayful,
        pushNudgeAutoPayBodyDry,
      ),
      NudgeLine.autoAnswerAndPay => (
        pushNudgeAutoAnswerAndPayBody,
        pushNudgeAutoAnswerAndPayBodyPlayful,
        pushNudgeAutoAnswerAndPayBodyDry,
      ),
      NudgeLine.autoPayAndBring => (
        pushNudgeAutoPayAndBringBody,
        pushNudgeAutoPayAndBringBodyPlayful,
        pushNudgeAutoPayAndBringBodyDry,
      ),
    };
    return switch (voice) {
      NudgeVoice.standard => standard,
      NudgeVoice.playful => playful,
      NudgeVoice.dry => dry,
    };
  }
}
