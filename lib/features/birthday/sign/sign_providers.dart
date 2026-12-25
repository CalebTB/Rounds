import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/limits_providers.dart';

/// The most characters a note on a birthday card takes
/// (`birthday_note_max_length` in `app_config`, Decided 5), counted as the
/// server counts them. The field holds no more, with no counter, as the
/// chat box does.
final birthdayNoteMaxLengthProvider = FutureProvider<int>(
  (ref) => ref.watch(limitsRepositoryProvider).birthdayNoteMaxLength(),
);
