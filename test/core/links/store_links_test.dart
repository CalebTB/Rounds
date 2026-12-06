import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/links/store_links.dart';

void main() {
  test("an iPhone opens the app's App Store page", () {
    expect(
      storePage(TargetPlatform.iOS, appStoreId: '1234567890'),
      Uri.parse('https://apps.apple.com/app/id1234567890'),
    );
  });

  test('an iPhone build without APP_STORE_ID has no page', () {
    expect(storePage(TargetPlatform.iOS, appStoreId: ''), isNull);
  });

  test("Android opens the app's Google Play page, by its application id", () {
    expect(
      storePage(TargetPlatform.android),
      Uri.parse(
        'https://play.google.com/store/apps/details'
        '?id=${AppConfig.androidApplicationId}',
      ),
    );
  });

  test('other platforms have no page', () {
    expect(storePage(TargetPlatform.macOS), isNull);
  });
}
