import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// The app's page in the phone's own store, for Update required (Sprint
/// 15): the App Store on an iPhone, Google Play on Android. Null where
/// there is none: an iPhone build made without APP_STORE_ID, or any other
/// platform.
Uri? storePage(
  TargetPlatform platform, {
  String appStoreId = AppConfig.appStoreId,
  String androidApplicationId = AppConfig.androidApplicationId,
}) => switch (platform) {
  TargetPlatform.iOS when appStoreId.isNotEmpty => Uri.https(
    'apps.apple.com',
    '/app/id$appStoreId',
  ),
  TargetPlatform.android => Uri.https(
    'play.google.com',
    '/store/apps/details',
    {'id': androidApplicationId},
  ),
  _ => null,
};
