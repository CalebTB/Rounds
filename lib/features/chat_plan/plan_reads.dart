import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:flutter/widgets.dart' show StringCharacters;

import '../../core/theme/theme.dart';

/// Reads [provider]'s value once from [container], for a form opened from
/// a chat message (Chat piece 4, Part C): kept alive while it is read,
/// given up after `LoadingTiming.giveUpAfter`. Null when it can't be read,
/// so the action opens nothing rather than a half-filled form.
Future<T?> readOnce<T>(
  ProviderContainer container,
  ProviderListenable<Future<T>> provider,
) async {
  final read = container.listen(provider, (_, _) {});
  try {
    return await read.read().timeout(LoadingTiming.giveUpAfter);
  } on Object {
    return null;
  } finally {
    read.close();
  }
}

/// Reads [provider] again from [container], for a form that needs who is in
/// now: an open chat holds its reads as they were when it opened. What it
/// held when it can't be read again; null when it held nothing either.
Future<T?> readAgain<T>(
  ProviderContainer container,
  FutureProvider<T> provider,
) async {
  container.invalidate(provider);
  final read = container.listen(provider, (_, _) {});
  try {
    return await readOnce(container, provider.future) ?? read.read().value;
  } finally {
    read.close();
  }
}

/// [text] cut to its field's [max] characters, or null for none: a name
/// the plan reader found is cut by the form that takes it (Part G, G5).
String? cutTo(String? text, int? max) {
  if (text == null || max == null || text.characters.length <= max) {
    return text;
  }
  return text.characters.take(max).toString().trimRight();
}
