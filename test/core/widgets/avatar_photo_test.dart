// A profile photo shows wherever a face does (Sprint 11, decision 6): the
// photo replaces the ground and the initial once it has loaded; the
// initial shows while it loads, when it can't load and when there is none.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/photos/person_photo_providers.dart';
import 'package:rounds/core/photos/photo_providers.dart';
import 'package:rounds/core/photos/profile_photo_store.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/fake_profile_photos.dart';
import 'harness.dart';

const _priya = 'priya-id';
const _sam = 'sam-id';

Uri _linkOf(String path) => Uri.parse('https://photos.test/$path');

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Map<String, String> paths = const {},
  FakeProfilePhotoStore? store,
  ImageProvider Function(Uri link) image = TestPhoto.new,
}) async {
  await pumpComponent(
    tester,
    ProviderScope(
      overrides: [
        profilePhotoStoreProvider.overrideWithValue(
          store ?? FakeProfilePhotoStore(),
        ),
        profilePhotoPathsProvider.overrideWith((ref) async => paths),
        photoImageMakerProvider.overrideWithValue(image),
      ],
      child: Align(alignment: AlignmentDirectional.centerStart, child: child),
    ),
  );
  // The paths, then the link.
  await tester.pump();
  await tester.pump();
}

/// Lets [image] finish loading, as the phone does, then draws it.
Future<void> _load(WidgetTester tester, ImageProvider image) async {
  await tester.runAsync(
    () => precacheImage(
      image,
      tester.element(find.byType(AppAvatar).first),
      onError: (error, stack) {},
    ),
  );
  await tester.pump();
}

Finder _photoOf(ImageProvider image) => find.byWidgetPredicate(
  (widget) => widget is Image && widget.image == image,
);

void main() {
  testWidgets('a person with a photo shows it in place of the initial', (
    tester,
  ) async {
    const path = '$_priya/one.jpg';
    await _pump(
      tester,
      const AppAvatar(
        name: 'Priya',
        color: AvatarColor.sunny,
        personId: _priya,
      ),
      paths: {_priya: path},
    );
    final photo = TestPhoto(_linkOf(path));
    await _load(tester, photo);
    expect(_photoOf(photo), findsOneWidget);
    expect(find.text('P'), findsNothing);
    expect(tester.getSize(find.byType(AppAvatar)).width, AppSizes.avatarSm);
  });

  testWidgets('a person with no photo shows their initial', (tester) async {
    await _pump(
      tester,
      const AppAvatar(
        name: 'Priya',
        color: AvatarColor.sunny,
        personId: _priya,
      ),
      paths: {_sam: '$_sam/one.jpg'},
    );
    expect(find.text('P'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('the initial shows while the link and the photo load, at the '
      'same size', (tester) async {
    const path = '$_priya/two.jpg';
    final store = FakeProfilePhotoStore()..hold = Completer<void>();
    await _pump(
      tester,
      const AppAvatar(
        name: 'Priya',
        color: AvatarColor.sunny,
        personId: _priya,
      ),
      paths: {_priya: path},
      store: store,
    );
    expect(store.linked, [path]);
    expect(find.text('P'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    store.hold!.complete();
    await tester.pump();
    await tester.pump();
    // The link is in, the photo still loading: still the initial.
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('P'), findsOneWidget);
    expect(tester.getSize(find.byType(AppAvatar)).width, AppSizes.avatarSm);

    await _load(tester, TestPhoto(_linkOf(path)));
    expect(find.text('P'), findsNothing);
  });

  testWidgets('a photo that can\'t load leaves the initial', (tester) async {
    final broken = BrokenTestPhoto();
    await _pump(
      tester,
      const AppAvatar(
        name: 'Priya',
        color: AvatarColor.sunny,
        personId: _priya,
      ),
      paths: {_priya: '$_priya/three.jpg'},
      image: (_) => broken,
    );
    await _load(tester, broken);
    expect(find.text('P'), findsOneWidget);
  });

  testWidgets('a link that can\'t be had leaves the initial', (tester) async {
    final store = FakeProfilePhotoStore()
      ..linkFailure = const ProfilePhotoFailure(ProfilePhotoProblem.refused);
    await _pump(
      tester,
      const AppAvatar(
        name: 'Priya',
        color: AvatarColor.sunny,
        personId: _priya,
      ),
      paths: {_priya: '$_priya/four.jpg'},
      store: store,
    );
    await tester.pump();
    expect(find.text('P'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a stack shows the photos of the people who have one', (
    tester,
  ) async {
    const path = '$_sam/five.jpg';
    await _pump(
      tester,
      const AppAvatarStack(
        semanticLabel: '2 going',
        people: [
          (name: 'Sam', color: AvatarColor.plum, photo: null, id: _sam),
          (name: 'Priya', color: AvatarColor.sunny, photo: null, id: _priya),
        ],
      ),
      paths: {_sam: path},
    );
    final photo = TestPhoto(_linkOf(path));
    await _load(tester, photo);
    expect(_photoOf(photo), findsOneWidget);
    expect(find.text('S'), findsNothing);
    expect(find.text('P'), findsOneWidget);
  });
}
