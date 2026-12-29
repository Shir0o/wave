import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void mockPlatformChannels() {
  TestWidgetsFlutterBinding.ensureInitialized();
  FlutterSecureStorage.setMockInitialValues({});

  // Mock device_info_plus channel
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/device_info'),
        (MethodCall methodCall) async {
          if (methodCall.method == 'getDeviceInfo') {
            return {
              // Android keys
              'version': {'sdkInt': 34},
              'board': 'mock_board',
              'brand': 'mock_brand',
              'device': 'mock_device',
              'display': 'mock_display',
              'fingerprint': 'mock_fingerprint',
              'hardware': 'mock_hardware',
              'host': 'mock_host',
              'id': 'mock_id',
              'manufacture': 'mock_manufacture',
              'model': 'mock_model',
              'product': 'mock_product',
              'supported32BitAbis': <String>[],
              'supported64BitAbis': <String>[],
              'supportedAbis': <String>[],
              'tags': 'mock_tags',
              'type': 'mock_type',
              'isPhysicalDevice': false,
              'systemFeatures': <String>[],

              // iOS keys
              'name': 'mock_ios_device',
              'systemName': 'iOS',
              'systemVersion': '17.0',
              'modelName': 'iPhone',
              'localizedModel': 'iPhone',
              'freeDiskSize': 10000000,
              'totalDiskSize': 10000000,
              'physicalRamSize': 4000,
              'availableRamSize': 2000,
              'isiOSAppOnMac': false,
              'isiOSAppOnVision': false,
              'utsname': {
                'sysname': 'mock_sysname',
                'nodename': 'mock_nodename',
                'release': 'mock_release',
                'version': 'mock_version',
                'machine': 'mock_machine',
              },
            };
          }
          return null;
        },
      );

  // Mock health plugin channel
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_health'), (
        MethodCall methodCall,
      ) async {
        switch (methodCall.method) {
          case 'getHealthConnectSdkStatus':
            return 3; // SDK installed/available
          case 'hasPermissions':
            return true;
          case 'requestAuthorization':
            return true;
          case 'getData':
            return [];
          case 'writeData':
          case 'writeMeal':
            return true;
          case 'getTotalStepsInInterval':
            return 0;
          case 'installHealthConnect':
          case 'configure':
            return true;
          default:
            return null;
        }
      });
}

/// Prefs for a connected user with only the given permission switches on.
/// The saved descriptions are the old ones, as on an updated phone.
Map<String, Object> connectedPrefs({
  double goal = 128,
  bool activity = false,
  bool weight = false,
}) => {
  'hasCompletedOnboarding': true,
  'healthConnectConnected': true,
  'goalOz': goal,
  'permissions': jsonEncode([
    {'label': 'Read hydration', 'desc': 'old', 'enabled': false},
    {'label': 'Write hydration', 'desc': 'old', 'enabled': false},
    {'label': 'Nutrition', 'desc': 'old', 'enabled': false},
    {'label': 'Activity & workouts', 'desc': 'old', 'enabled': activity},
    {'label': 'Body weight', 'desc': 'old', 'enabled': weight},
  ]),
};

/// Makes the mocked health plugin report [steps] today and [weightKg].
void mockHealthReadings({int steps = 0, double? weightKg}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_health'), (
        call,
      ) async {
        switch (call.method) {
          case 'getHealthConnectSdkStatus':
            return 3;
          case 'getTotalStepsInInterval':
            return steps;
          case 'getData':
            final now = DateTime.now().millisecondsSinceEpoch;
            return [
              if (weightKg != null)
                {
                  'uuid': 'w1',
                  'value': weightKg,
                  'date_from': now,
                  'date_to': now,
                  'source_id': 'scale',
                  'source_name': 'scale',
                },
            ];
          case 'getDataPage':
            return null;
          default:
            return true;
        }
      });
}
