import '../../l10n/generated/app_localizations.dart';

/// How a group's nudges are worded (plus-2, Builds 2). The words change;
/// the names, times and amounts in them never do.
enum NudgeVoice {
  /// The words nudges always had.
  standard('standard'),
  playful('playful'),
  dry('dry');

  const NudgeVoice(this.serverName);

  /// Its name on the server: what `nudge_voice` answers, and a nudge's
  /// `data.voice`.
  final String serverName;

  /// The voice the server calls [name]. None, or one this build doesn't
  /// know, is [standard], as `send-push` reads it.
  static NudgeVoice fromServer(Object? name) => values.firstWhere(
    (voice) => voice.serverName == name,
    orElse: () => standard,
  );

  /// Its name (V2NudgeVoice): "Playful".
  String label(AppLocalizations strings) => switch (this) {
    standard => strings.nudgeVoiceStandard,
    playful => strings.nudgeVoicePlayful,
    dry => strings.nudgeVoiceDry,
  };

  /// The line under its name (V2NudgeVoice): "A little silly".
  String detail(AppLocalizations strings) => switch (this) {
    standard => strings.nudgeVoiceStandardDetail,
    playful => strings.nudgeVoicePlayfulDetail,
    dry => strings.nudgeVoiceDryDetail,
  };
}
