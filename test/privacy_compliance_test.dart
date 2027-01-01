import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  bool hasFalseKey(String plist, String key) =>
      RegExp('<key>$key</key>\\s*<false\\s*/>').hasMatch(plist);

  int countFalseKey(String plist, String key) =>
      RegExp('<key>$key</key>\\s*<false\\s*/>').allMatches(plist).length;

  group('Privacy compliance artifacts', () {
    test('iOS privacy manifest declares required APIs and data types', () {
      final manifest = File('ios/Runner/PrivacyInfo.xcprivacy');
      expect(manifest.existsSync(), isTrue);

      final plist = manifest.readAsStringSync();
      expect(hasFalseKey(plist, 'NSPrivacyTracking'), isTrue);
      expect(
        RegExp(
          r'<key>NSPrivacyTrackingDomains</key>\s*<array\s*/>',
        ).hasMatch(plist),
        isTrue,
      );
      expect(plist, contains('NSPrivacyAccessedAPICategoryUserDefaults'));
      expect(plist, contains('CA92.1'));
      expect(plist, contains('NSPrivacyCollectedDataTypeHealth'));
      expect(plist, contains('NSPrivacyCollectedDataTypeFitness'));
      expect(countFalseKey(plist, 'NSPrivacyCollectedDataTypeTracking'), 2);
      expect(countFalseKey(plist, 'NSPrivacyCollectedDataTypeLinked'), 2);
    });

    test('iOS privacy manifest is bundled in Runner resources', () {
      final pbxproj = File(
        'ios/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync();

      expect(pbxproj, contains('PrivacyInfo.xcprivacy'));
      expect(pbxproj, contains('PrivacyInfo.xcprivacy in Resources'));
    });

    test('Android blocks screenshots and task-switcher snapshots', () {
      final activity = File(
        'android/app/src/main/kotlin/com/twang/wave/MainActivity.kt',
      ).readAsStringSync();

      expect(activity, contains('WindowManager.LayoutParams.FLAG_SECURE'));
      expect(
        RegExp(
          r'window\.setFlags\(\s*WindowManager\.LayoutParams\.FLAG_SECURE',
        ).hasMatch(activity),
        isTrue,
      );
    });

    test('iOS overlays the app while inactive to hide snapshots', () {
      final sceneDelegate = File(
        'ios/Runner/SceneDelegate.swift',
      ).readAsStringSync();

      expect(sceneDelegate, contains('sceneWillResignActive'));
      expect(sceneDelegate, contains('sceneDidBecomeActive'));
      expect(sceneDelegate, contains('addSubview'));
      expect(sceneDelegate, contains('removeFromSuperview'));
    });
  });
}
