import 'package:flutter/foundation.dart';

/// A chat poll's limits, from `app_config` (Chat piece 2): the most
/// choices one poll holds (`poll_choices_max_count`) and a choice's
/// longest label (`poll_choice_max_length`). The question has an event
/// title's limit (`EventLimits.title`, Part A's A5).
///
/// Lengths are counted as the server counts them: in code points, as
/// [EventLimits] are. The app writes no number of its own.
@immutable
class ChatPollLimits {
  const ChatPollLimits({
    required this.choicesMaxCount,
    required this.choiceMaxLength,
  });

  final int choicesMaxCount;
  final int choiceMaxLength;

  @override
  bool operator ==(Object other) =>
      other is ChatPollLimits &&
      other.choicesMaxCount == choicesMaxCount &&
      other.choiceMaxLength == choiceMaxLength;

  @override
  int get hashCode => Object.hash(choicesMaxCount, choiceMaxLength);

  @override
  String toString() => 'ChatPollLimits($choicesMaxCount, $choiceMaxLength)';
}
