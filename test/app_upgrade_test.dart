import 'dart:convert';

import 'package:pwa/constants/strings.dart';
import 'package:pwa/services/auth.service.dart';
import 'package:pwa/services/storage.service.dart';
import 'package:pwa/utils/data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('App Upgrade uses the app minimum and its Force Update setting', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final appRule = <String, dynamic>{'android': '69', 'force': '1'};
    final settings = {
      'strings': {
        'upgrade': {
          'customer': appRule,
          'vendor': {'android': '9999', 'force': '1'},
        },
      },
    };

    SharedPreferences.setMockInitialValues({});
    await StorageService.getPrefs();
    await AppStrings.saveAppSettingsToStorage(jsonEncode(settings));
    await AppStrings.getAppSettingsFromStorage();

    versionCode = '68';
    expect(AuthService.device(), 'android');
    expect(AuthService.isUpgradeForced(), isTrue);
    expect(AuthService.shouldUpgrade(), isTrue);

    appRule['force'] = '0';
    await AppStrings.saveAppSettingsToStorage(jsonEncode(settings));
    await AppStrings.getAppSettingsFromStorage();
    expect(AuthService.shouldUpgrade(), isTrue);
    expect(AuthService.isUpgradeForced(), isFalse);

    versionCode = '69';
    expect(AuthService.shouldUpgrade(), isFalse);
    versionCode = '70';
    expect(AuthService.shouldUpgrade(), isFalse);
  });
}
