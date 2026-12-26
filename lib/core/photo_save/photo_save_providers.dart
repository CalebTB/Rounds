import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'gal_photo_saver.dart';
import 'photo_saver.dart';

/// What every feature saves a photo to the phone through.
final photoSaverProvider = Provider<PhotoSaver>((ref) => const GalPhotoSaver());
