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

/// Stands in for Health Connect, or for Apple Health with [hidesReads], and
/// remembers what the app asked for. Accesses read like 'WATER read'.
class FakeHealth {
  FakeHealth({this.picks = const {}, this.hidesReads = false}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_health'),
          _answer,
        );
    addTearDown(mockPlatformChannels);
  }

  /// What the user allows when asked.
  Set<String> picks;

  /// Apple Health does not tell apps whether read access was granted.
  final bool hidesReads;

  bool failsToAsk = false;
  final Set<String> granted = {};
  final List<List<String>> requests = [];

  Future<Object?> _answer(MethodCall call) async {
    switch (call.method) {
      case 'hasPermissions':
        final asked = _accesses(call);
        if (hidesReads && asked.any((a) => a.endsWith('read'))) return null;
        return granted.containsAll(asked);
      case 'requestAuthorization':
        if (failsToAsk) throw PlatformException(code: 'ERROR');
        final asked = _accesses(call);
        requests.add(asked);
        granted.addAll(picks.intersection(asked.toSet()));
        return hidesReads || granted.any(asked.contains);
      case 'getData':
        return [];
      case 'getDataPage':
        return null;
      case 'getTotalStepsInInterval':
        return 0;
      default:
        return true;
    }
  }

  List<String> _accesses(MethodCall call) {
    final args = call.arguments as Map;
    final types = args['types'] as List;
    final access = args['permissions'] as List;
    return [
      for (var i = 0; i < types.length; i++)
        '${types[i]} ${access[i] == 0 ? 'read' : 'write'}',
    ];
  }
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
