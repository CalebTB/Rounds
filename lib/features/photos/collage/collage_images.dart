import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/state/no_retry.dart';
import '../data/photo_reads.dart';

/// The opened picture at a photo's path (`EventPhoto.path` or
/// `.smallPath`), for a collage, which is drawn rather than built from
/// widgets; null when the photo is gone. It fails when the picture can't be
/// fetched or opened.
///
/// It reads the same images the tiles and the open photo show, so one
/// already seen is there at once. Kept while something watches it, and
/// read once: a link growing old doesn't fetch the picture again.
final collageImageProvider = FutureProvider.autoDispose
    .family<ui.Image?, String>((ref, path) async {
      final provider = await ref.read(eventPhotoImageProvider(path).future);
      if (provider == null) return null;
      final info = await _open(provider);
      if (!ref.mounted) {
        info.dispose();
        return null;
      }
      ref.onDispose(info.dispose);
      return info.image;
    }, retry: noAutomaticRetry);

/// Forgets a picture that couldn't be read, so it is asked for again.
void retryCollageImage(WidgetRef ref, String path) {
  ref
    ..invalidate(eventPhotoImageProvider(path))
    ..invalidate(collageImageProvider(path));
}

/// The first frame of [provider]'s picture.
Future<ImageInfo> _open(ImageProvider provider) {
  final opened = Completer<ImageInfo>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (opened.isCompleted) return info.dispose();
      opened.complete(info);
      stream.removeListener(listener);
    },
    onError: (error, stack) {
      if (opened.isCompleted) return;
      opened.completeError(error, stack);
      stream.removeListener(listener);
    },
  );
  stream.addListener(listener);
  return opened.future;
}
