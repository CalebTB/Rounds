import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Google's emoji picker (`androidx.emoji2:emoji2-emojipicker`), drawn
/// inside a Flutter screen for the emoji test (limits-1 Part T). The view
/// itself is made in `EmojiTest.kt`.
///
/// Flutter has two ways of showing an Android view, and the test tries
/// both, because they differ in how well they scroll and in what can be
/// drawn over and under them:
///
/// - [hybrid] false: Flutter draws the view into its own picture (the
///   default, `AndroidView`). Blur, fades and clips around it all work.
/// - [hybrid] true: Android draws the view itself, between Flutter's
///   layers (`initExpensiveAndroidView`). Scrolls like any Android view,
///   and costs more around it.
///
/// [dark] and [ground] are sent to the view when it is made, so it follows
/// the app's own light or dark, not only the phone's.
class EmojiTestPicker extends StatelessWidget {
  const EmojiTestPicker({
    super.key,
    required this.hybrid,
    required this.dark,
    required this.ground,
  });

  final bool hybrid;
  final bool dark;
  final Color ground;

  static const String viewType = 'rounds/emoji_test_picker';

  @override
  Widget build(BuildContext context) {
    final creation = <String, Object?>{
      'dark': dark,
      'ground': ground.toARGB32(),
    };
    // The picker scrolls and holds: every touch on it is its own.
    final gestures = <Factory<OneSequenceGestureRecognizer>>{
      const Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
    };
    // A new view when light or dark changes, since it reads them once.
    final key = ValueKey('$hybrid $dark ${ground.toARGB32()}');
    if (!hybrid) {
      return AndroidView(
        key: key,
        viewType: viewType,
        creationParams: creation,
        creationParamsCodec: const StandardMessageCodec(),
        gestureRecognizers: gestures,
      );
    }
    return PlatformViewLink(
      key: key,
      viewType: viewType,
      surfaceFactory: (context, controller) => AndroidViewSurface(
        controller: controller as AndroidViewController,
        gestureRecognizers: gestures,
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
      ),
      onCreatePlatformView: (params) =>
          PlatformViewsService.initExpensiveAndroidView(
              id: params.id,
              viewType: viewType,
              layoutDirection: TextDirection.ltr,
              creationParams: creation,
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => params.onFocusChanged(true),
            )
            ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
            ..create(),
    );
  }
}
