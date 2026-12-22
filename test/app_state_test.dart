import 'dart:convert';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/security/local_encryption.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

void main() {
  // Ensure Flutter binding is initialized for SharedPreferences mock
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('AppState Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'initialization with default settings when no preferences exist',
      () async {
        final state = AppState();
        // Wait for preferences to load asynchronously
        await Future.delayed(const Duration(milliseconds: 100));

        expect(state.currentScreen, 'onboard');
        expect(state.hasCompletedOnboarding, false);
        expect(state.goalOz, 100.0);
        expect(state.isDarkTheme, false);
        expect(state.unit, 'oz');
        expect(state.entries, isEmpty); // fresh installs start empty
        expect(state.adaptiveReminders, true);
        expect(state.reminderInterval, 90);
        expect(state.healthConnectConnected, false);
        expect(state.lastSyncStr, 'never');
        expect(state.permissions.length, 5);
        expect(state.aiText, '');
        expect(state.aiResult, isNull);
        expect(state.onbGoal, 100.0);
        expect(state.onbConnect, false);
        expect(state.toastMessage, isNull);
        expect(state.exportData()['entries'], isEmpty);
      },
    );

    test('initialization loads settings from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        'goalOz': 120.0,
        'isDarkTheme': true,
        'unit': 'ml',
        'adaptiveReminders': false,
        'reminderInterval': 60,
        'healthConnectConnected': false,
        'entries':
            '[{"id":"10","name":"Apple Juice","icon":"local_bar","oz":10.0,"hydration":8.5,"time":"2026-07-06T10:00:00Z","source":"AI"}]',
        'reminders': '[{"time":"10:00 AM","enabled":true}]',
        'permissions': '[{"label":"Test","desc":"Desc","enabled":false}]',
      });

      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 100));

      expect(state.goalOz, 120.0);
      expect(state.isDarkTheme, true);
      expect(state.unit, 'ml');
      expect(state.adaptiveReminders, false);
      expect(state.reminderInterval, 60);
      expect(state.healthConnectConnected, false);
      expect(state.entries.length, 1);
      expect(state.entries[0].name, 'Apple Juice');
      expect(state.reminders.length, 1);
      expect(state.reminders[0]['time'], '10:00 AM');
      expect(state.permissions.length, 1);
      expect(state.permissions[0]['enabled'], false);
    });

    test('navigateTo changes current screen', () {
      final state = AppState();
      state.navigateTo('settings');
      expect(state.currentScreen, 'settings');

      state.navigateTo('onboard');
      expect(state.currentScreen, 'onboard');
      expect(state.onbGoal, state.goalOz);
      expect(state.onbConnect, state.healthConnectConnected);
    });

    test('showToast sets and clears toastMessage after delay', () async {
      final state = AppState();
      state.showToast('Test Toast');
      expect(state.toastMessage, 'Test Toast');

      // Toast is cleared after 1900ms
      await Future.delayed(const Duration(milliseconds: 2000));
      expect(state.toastMessage, isNull);
    });

    test('toggleTheme updates theme setting and saves to prefs', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(state.isDarkTheme, false);
      state.toggleTheme();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(state.isDarkTheme, true);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('isDarkTheme'), true);
    });

    test('setUnit updates unit setting and saves to prefs', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(state.unit, 'oz');
      state.setUnit('ml');
      await Future.delayed(const Duration(milliseconds: 50));
      expect(state.unit, 'ml');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('unit'), 'ml');
    });

    test('addDrinkEntry adds entry and shows toast', () {
      final state = AppState();
      final entry = DrinkEntry(
        id: 'new-id',
        name: 'Soda',
        icon: 'local_drink',
        oz: 12.0,
        hydration: 9.0,
        time: DateTime.now(),
        source: 'Manual',
      );

      state.addDrinkEntry(entry);
      expect(state.entries.contains(entry), true);
      expect(state.toastMessage, '+12 oz Soda');
    });

    test('quickAdd methods add corresponding drink entries', () {
      final state = AppState();
      final initialLength = state.entries.length;

      state.quickAddGlass();
      expect(state.entries.length, initialLength + 1);
      expect(state.entries.last.name, 'Water');
      expect(state.entries.last.oz, 8.0);

      state.quickAddBottle();
      expect(state.entries.length, initialLength + 2);
      expect(state.entries.last.name, 'Water');
      expect(state.entries.last.oz, 16.0);

      state.quickAddCoffee();
      expect(state.entries.length, initialLength + 3);
      expect(state.entries.last.name, 'Coffee');
      expect(state.entries.last.oz, 12.0);
    });

    test('removeEntry removes entry by ID', () {
      final state = AppState();
      final entry = DrinkEntry(
        id: 'temp-id',
        name: 'Water',
        icon: 'water_drop',
        oz: 8.0,
        hydration: 8.0,
        time: DateTime.now(),
        source: 'Quick add',
      );
      state.addDrinkEntry(entry);
      expect(state.entries.any((e) => e.id == 'temp-id'), true);

      state.removeEntry('temp-id');
      expect(state.entries.any((e) => e.id == 'temp-id'), false);
    });

    test('setAiText parses input and updates state', () {
      final state = AppState();
      state.setAiText('16 oz cold brew');
      expect(state.aiText, '16 oz cold brew');
      expect(state.aiResult, isNotNull);
      expect(state.aiResult!.items[0].name, 'Coffee');

      state.setAiText('');
      expect(state.aiText, '');
      expect(state.aiResult, isNull);
    });

    test('clearAi resets AI states', () {
      final state = AppState();
      state.setAiText('16 oz cold brew');
      state.clearAi();
      expect(state.aiText, '');
      expect(state.aiResult, isNull);
    });

    test('confirmAiLog logs items, clears state, and navigates home', () {
      final state = AppState();
      state.setAiText('16 oz coffee');
      final initialEntriesCount = state.entries.length;

      state.confirmAiLog();
      expect(state.entries.length, initialEntriesCount + 1);
      expect(state.entries.last.name, 'Coffee');
      expect(state.entries.last.oz, 16.0);
      expect(state.aiText, '');
      expect(state.aiResult, isNull);
      expect(state.currentScreen, 'home');
    });

    test('confirmAiLog does nothing if aiResult is null or empty', () {
      final state = AppState();
      state.clearAi();
      final initialEntriesCount = state.entries.length;

      state.confirmAiLog();
      expect(state.entries.length, initialEntriesCount);
    });

    test('toggleAdaptiveReminders flips active setting', () {
      final state = AppState();
      final initial = state.adaptiveReminders;
      state.toggleAdaptiveReminders();
      expect(state.adaptiveReminders, !initial);
    });

    test('incrementInterval and decrementInterval enforce bounds', () {
      final state = AppState();

      // Standard interval starts at 90
      state.incrementInterval();
      expect(state.reminderInterval, 105);

      state.decrementInterval();
      expect(state.reminderInterval, 90);

      // Decrease to bounds (30)
      for (int i = 0; i < 10; i++) {
        state.decrementInterval();
      }
      expect(state.reminderInterval, 30);
      state.decrementInterval(); // should remain at 30
      expect(state.reminderInterval, 30);

      // Increase to bounds (240)
      for (int i = 0; i < 20; i++) {
        state.incrementInterval();
      }
      expect(state.reminderInterval, 240);
      state.incrementInterval(); // should remain at 240
      expect(state.reminderInterval, 240);
    });

    test('reminders start empty instead of a fabricated schedule', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(state.reminders, isEmpty);
    });

    test('toggleReminderRow toggles enabled state of item', () async {
      SharedPreferences.setMockInitialValues({
        'reminders':
            '[{"time":"8:00 AM","enabled":true},{"time":"9:00 AM","enabled":true},{"time":"10:00 AM","enabled":true}]',
      });
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      final initial = state.reminders[2]['enabled'];
      state.toggleReminderRow(2);
      expect(state.reminders[2]['enabled'], !initial);
    });

    test(
      'toggleHealthConnect and syncNow update Health Connect status',
      () async {
        final state = AppState();
        // Let init complete
        await Future.delayed(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, false);

        // Opt in (async path — _requestHealthPermissions is awaited internally)
        state.toggleHealthConnect();
        await Future.delayed(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, true);
        expect(state.lastSyncStr, 'just now');

        // Disconnect (sync path — no async needed since already connected)
        state.toggleHealthConnect();
        await Future.delayed(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, false);
        expect(state.toastMessage, 'Disconnected');

        // Reconnect
        state.toggleHealthConnect();
        await Future.delayed(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, true);

        await state.syncNow();
        expect(state.lastSyncStr, 'just now');
        expect(state.toastMessage, 'Synced with Health Connect');
      },
    );

    test('togglePermission flips the toggle at the index', () {
      final state = AppState();
      final initial = state.permissions[1]['enabled'];
      state.togglePermission(1);
      expect(state.permissions[1]['enabled'], !initial);
    });

    test('Health Connect permissions default to all opt-in', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(state.permissions, hasLength(5));
      for (final perm in state.permissions) {
        expect(
          perm['enabled'],
          false,
          reason: '${perm['label']} should default to disabled',
        );
      }
    });

    test(
      'connecting requests each enabled Health Connect scope separately',
      () async {
        final requests = <List<String>>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('flutter_health'), (
              call,
            ) async {
              switch (call.method) {
                case 'hasPermissions':
                  return false;
                case 'requestAuthorization':
                  final args = Map<String, dynamic>.from(call.arguments as Map);
                  requests.add(List<String>.from(args['types'] as List));
                  return true;
                case 'getHealthConnectSdkStatus':
                  return 3;
                case 'getData':
                  return [];
                case 'getTotalStepsInInterval':
                  return 0;
                default:
                  return true;
              }
            });
        addTearDown(mockPlatformChannels);

        final state = AppState();
        await Future.delayed(const Duration(milliseconds: 100));
        state.togglePermission(0);
        state.togglePermission(1);
        expect(state.permissions[0]['enabled'], true);
        expect(state.permissions[1]['enabled'], true);

        state.toggleHealthConnect();
        await Future.delayed(const Duration(milliseconds: 200));

        expect(state.healthConnectConnected, true);
        expect(requests, hasLength(2));
        await state.syncNow();
      },
    );

    test('adjustOnbGoal adjusts goal within limits of 48 and 200', () {
      final state = AppState();
      expect(state.onbGoal, 100.0);

      state.adjustOnbGoal(20.0);
      expect(state.onbGoal, 120.0);

      state.adjustOnbGoal(-100.0); // should clamp to 48
      expect(state.onbGoal, 48.0);

      state.adjustOnbGoal(200.0); // should clamp to 200
      expect(state.onbGoal, 200.0);
    });

    test('toggleOnbConnect flips the connect toggle', () {
      final state = AppState();
      final initial = state.onbConnect;
      state.toggleOnbConnect();
      expect(state.onbConnect, !initial);
    });

    test('finishOnboarding copies values to state and navigates home', () {
      final state = AppState();
      state.adjustOnbGoal(50.0); // onboard goal is 150
      // Health Connect consent defaults to opted out.

      state.finishOnboarding();
      expect(state.goalOz, 150.0);
      expect(state.healthConnectConnected, false);
      expect(state.currentScreen, 'home');
      expect(state.toastMessage, "You're all set");
    });

    test(
      'finishOnboarding resets connection when Health permissions denied',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('flutter_health'), (
              call,
            ) async {
              switch (call.method) {
                case 'hasPermissions':
                case 'requestAuthorization':
                  return false;
                case 'getHealthConnectSdkStatus':
                  return 3;
                case 'getData':
                  return [];
                case 'getTotalStepsInInterval':
                  return 0;
                default:
                  return true;
              }
            });
        addTearDown(mockPlatformChannels);

        final state = AppState();
        await Future.delayed(const Duration(milliseconds: 100));
        state.togglePermission(0);
        state.toggleOnbConnect();
        expect(state.onbConnect, true);

        await state.finishOnboarding();
        expect(state.healthConnectConnected, false);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('healthConnectConnected'), false);
      },
    );

    test('totalConsumedToday and weeklyHydrationData calculations', () {
      final state = AppState();

      // Let's clear mock entries first to get clean results
      state.entries.clear();
      expect(state.totalConsumedToday, 0.0);

      final today = DateTime.now();
      state.addDrinkEntry(
        DrinkEntry(
          id: 'e1',
          name: 'Water',
          icon: 'water_drop',
          oz: 12.0,
          hydration: 12.0,
          time: today,
          source: 'Quick add',
        ),
      );
      state.addDrinkEntry(
        DrinkEntry(
          id: 'e2',
          name: 'Coffee',
          icon: 'local_cafe',
          oz: 8.0,
          hydration: 6.4,
          time: today,
          source: 'Quick add',
        ),
      );

      // Add an entry with yesterday's time to ensure it is not counted today
      state.addDrinkEntry(
        DrinkEntry(
          id: 'e3',
          name: 'Water',
          icon: 'water_drop',
          oz: 16.0,
          hydration: 16.0,
          time: today.subtract(const Duration(days: 1)),
          source: 'Quick add',
        ),
      );

      expect(state.totalConsumedToday, 18.4);
      expect(state.weeklyHydrationData.last, 18.4);
      expect(state.weeklyHydrationData.length, 7);
    });

    test(
      'Health Connect permission types and writing Coffee works without throwing',
      () async {
        final state = AppState();

        // Verify permissions list length and details
        expect(state.permissions[2]['label'], 'Nutrition');

        // Log Coffee to trigger writeNutritionToHealthConnect code path
        state.addDrinkEntry(
          DrinkEntry(
            id: 'coffee-test-id',
            name: 'Coffee',
            icon: 'local_cafe',
            oz: 8.0,
            hydration: 6.4,
            time: DateTime.now(),
            source: 'Quick add',
          ),
        );

        // Ensure no exceptions were thrown and entry is registered in state
        expect(state.entries.any((e) => e.id == 'coffee-test-id'), true);
      },
    );

    test(
      'setWakeTime and setSleepTime update time settings and persist',
      () async {
        final state = AppState();
        await Future.delayed(const Duration(milliseconds: 300));

        state.setWakeTime('6:30 AM');
        state.setSleepTime('11:00 PM');

        expect(state.wakeTime, '6:30 AM');
        expect(state.sleepTime, '11:00 PM');

        await Future.delayed(const Duration(milliseconds: 50));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('wakeTime'), '6:30 AM');
        expect(prefs.getString('sleepTime'), '11:00 PM');
      },
    );

    test('currentStreak calculates consecutive days meeting goal', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 150));
      state.entries.clear();

      final now = DateTime.now();

      // Today: met goal (100 oz)
      state.addDrinkEntry(
        DrinkEntry(
          id: 's1',
          name: 'Water',
          icon: 'water_drop',
          oz: 100.0,
          hydration: 100.0,
          time: now,
          source: 'Test',
        ),
      );

      // Yesterday: met goal (100 oz)
      state.addDrinkEntry(
        DrinkEntry(
          id: 's2',
          name: 'Water',
          icon: 'water_drop',
          oz: 100.0,
          hydration: 100.0,
          time: now.subtract(const Duration(days: 1)),
          source: 'Test',
        ),
      );

      // 2 days ago: met goal (100 oz)
      state.addDrinkEntry(
        DrinkEntry(
          id: 's3',
          name: 'Water',
          icon: 'water_drop',
          oz: 100.0,
          hydration: 100.0,
          time: now.subtract(const Duration(days: 2)),
          source: 'Test',
        ),
      );

      // 3 days ago: missed goal (30 oz) -> breaks streak
      state.addDrinkEntry(
        DrinkEntry(
          id: 's4',
          name: 'Water',
          icon: 'water_drop',
          oz: 30.0,
          hydration: 30.0,
          time: now.subtract(const Duration(days: 3)),
          source: 'Test',
        ),
      );

      expect(state.currentStreak, 3);
    });

    test(
      'weeklyHydrationData sums entries for each of the last 7 calendar days',
      () async {
        final state = AppState();
        await Future.delayed(const Duration(milliseconds: 50));
        state.entries.clear();

        final now = DateTime.now();
        // Add entry 3 days ago
        state.addDrinkEntry(
          DrinkEntry(
            id: 'w1',
            name: 'Water',
            icon: 'water_drop',
            oz: 50.0,
            hydration: 50.0,
            time: now.subtract(const Duration(days: 3)),
            source: 'Test',
          ),
        );

        final weeklyData = state.weeklyHydrationData;
        expect(weeklyData.length, 7);
        // Index 3 (3 days ago from today, which is index 6) should be 50.0
        expect(weeklyData[3], 50.0);
      },
    );

    test('hydrationInsight returns dynamic recommendations', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.entries.clear();

      expect(state.hydrationInsight, isNotEmpty);
    });

    test('otherApps are labeled as unavailable placeholders', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));

      expect(state.otherApps.map((a) => a['name']), ['Fitbit']);
      for (final app in state.otherApps) {
        expect(app['status'], 'Not available');
        expect(app.containsKey('connected'), isFalse);
      }
    });

    test('entries are encrypted at rest and survive a reload', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.entries.clear();
      state.addDrinkEntry(
        DrinkEntry(
          id: 'secret-1',
          name: 'Water',
          icon: 'water_drop',
          oz: 16.0,
          hydration: 16.0,
          time: DateTime.utc(2026, 12, 15, 10),
          source: 'Quick add',
        ),
      );
      await Future.delayed(const Duration(milliseconds: 100));

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString('entriesEncrypted');
      expect(stored, isNotNull);
      expect(stored, startsWith('v2:'));
      expect(stored, isNot(contains('Water')));
      expect(stored, isNot(contains('secret-1')));
      expect(prefs.getString('entries'), isNull);

      final reloaded = AppState();
      await Future.delayed(const Duration(milliseconds: 150));
      expect(
        reloaded.entries.any((e) => e.id == 'secret-1' && e.name == 'Water'),
        isTrue,
      );
    });

    test('unreadable encrypted entries do not reseed prototype data', () async {
      SharedPreferences.setMockInitialValues({
        'entriesEncrypted': 'v1:not-base64:not-base64',
      });

      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 150));

      expect(state.entries, isEmpty);
    });

    test('legacy plaintext entries migrate to encrypted storage', () async {
      SharedPreferences.setMockInitialValues({
        'entries':
            '[{"id":"legacy-1","name":"Coffee","icon":"local_cafe","oz":12.0,"hydration":10.0,"time":"2026-07-06T10:00:00Z","source":"AI"}]',
      });

      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 150));

      expect(state.entries.length, 1);
      expect(state.entries.first.id, 'legacy-1');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('entries'), isNull);
      final migrated = prefs.getString('entriesEncrypted');
      expect(migrated, isNotNull);
      expect(migrated, startsWith('v2:'));
      expect(migrated, isNot(contains('Coffee')));
    });

    test('legacy v1 encrypted entries migrate to v2 on load', () async {
      final keyBytes = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
      FlutterSecureStorage.setMockInitialValues({
        LocalEncryption.keyName: base64Encode(keyBytes),
      });
      final legacyEncrypter = enc.Encrypter(
        enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc),
      );
      final iv = enc.IV.fromSecureRandom(16);
      final entriesJson = jsonEncode([
        {
          'id': 'legacy-v1',
          'name': 'Water',
          'icon': 'water_drop',
          'oz': 8.0,
          'hydration': 8.0,
          'time': '2026-07-06T10:00:00Z',
          'source': 'Quick add',
        },
      ]);
      final legacyPayload =
          'v1:${iv.base64}:${legacyEncrypter.encrypt(entriesJson, iv: iv).base64}';
      SharedPreferences.setMockInitialValues({
        'entriesEncrypted': legacyPayload,
      });

      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 150));

      expect(state.entries.length, 1);
      expect(state.entries.first.id, 'legacy-v1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('entriesEncrypted'), startsWith('v2:'));

      final reloaded = AppState();
      await Future.delayed(const Duration(milliseconds: 150));
      expect(reloaded.entries.single.id, 'legacy-v1');
    });

    test('exportDataJson includes settings and entries', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.entries.clear();
      state.addDrinkEntry(
        DrinkEntry(
          id: 'export-1',
          name: 'Water',
          icon: 'water_drop',
          oz: 8.0,
          hydration: 8.0,
          time: DateTime.utc(2026, 12, 15, 9),
          source: 'Quick add',
        ),
      );

      final export = jsonDecode(state.exportDataJson()) as Map<String, dynamic>;
      expect(export['app'], 'Wave');
      expect(export['schemaVersion'], 1);
      expect(export['settings']['unit'], 'oz');
      expect(export['settings']['reminders'], isA<List<dynamic>>());
      expect(export['settings']['permissions'], isA<List<dynamic>>());
      expect(export['settings']['syncedSteps'], 0);
      expect(export['settings']['syncedWeightLbs'], 0.0);
      final entries = export['entries'] as List<dynamic>;
      expect(entries.length, 1);
      expect((entries.first as Map<String, dynamic>)['id'], 'export-1');
    });

    test('deleteAllData clears logs, settings, and encryption key', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.addDrinkEntry(
        DrinkEntry(
          id: 'delete-me',
          name: 'Water',
          icon: 'water_drop',
          oz: 8.0,
          hydration: 8.0,
          time: DateTime.now(),
          source: 'Quick add',
        ),
      );
      state.setUnit('ml');
      state.toggleTheme();
      await Future.delayed(const Duration(milliseconds: 100));

      await state.deleteAllData();

      expect(state.entries, isEmpty);
      expect(state.unit, 'oz');
      expect(state.isDarkTheme, false);
      expect(state.healthConnectConnected, false);
      expect(state.toastMessage, 'All data deleted');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('entries'), isNull);
      expect(prefs.getString('entriesEncrypted'), isNull);
      expect(prefs.getKeys(), isEmpty);
      expect(
        await const FlutterSecureStorage().read(key: LocalEncryption.keyName),
        isNull,
      );

      // Reloading must not resurrect deleted data, seed entries, or recreate a key.
      final reloaded = AppState();
      await Future.delayed(const Duration(milliseconds: 150));
      expect(reloaded.entries, isEmpty);
      expect(reloaded.unit, 'oz');
      expect(
        await const FlutterSecureStorage().read(key: LocalEncryption.keyName),
        isNull,
      );
    });

    test('batch tracking, lastBatchEntries, repeatLast, and repeatOne', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.entries.clear();

      expect(state.lastBatchEntries(), isEmpty);

      final entry1 = DrinkEntry(
        id: 'b1_1',
        name: 'Coffee',
        icon: 'local_cafe',
        oz: 12.0,
        hydration: 10.0,
        time: DateTime.now(),
        source: 'AI log',
        batch: 2,
      );
      final entry2 = DrinkEntry(
        id: 'b1_2',
        name: 'Water',
        icon: 'water_drop',
        oz: 8.0,
        hydration: 8.0,
        time: DateTime.now(),
        source: 'AI log',
        batch: 2,
      );

      state.addDrinkEntry(entry1);
      state.addDrinkEntry(entry2);

      expect(state.lastBatchEntries().length, 2);
      expect(state.lastBatchEntries().first.name, 'Coffee');
      expect(state.lastBatchEntries().last.name, 'Water');

      // Test repeatOne
      state.repeatOne(entry1);
      expect(state.entries.length, 3);
      expect(state.entries.last.name, 'Coffee');
      expect(state.entries.last.source, 'Repeat');

      // Test repeatLast
      final prevCount = state.entries.length;
      state.repeatLast();
      // Should add the batch (which was 3, since repeatOne created a new batch 3)
      expect(state.entries.length, prevCount + 1);
      expect(state.currentScreen, 'home');
    });

    test(
      'onboarding controls adjust goal, toggle connect and finish',
      () async {
        final state = AppState();
        await Future.delayed(const Duration(milliseconds: 50));

        final initialGoal = state.onbGoal;
        state.adjustOnbGoal(10.0);
        expect(state.onbGoal, initialGoal + 10.0);

        final initialConnect = state.onbConnect;
        state.toggleOnbConnect();
        expect(state.onbConnect, !initialConnect);

        await state.finishOnboarding();
        expect(state.goalOz, initialGoal + 10.0);
        expect(state.currentScreen, 'home');
        expect(state.hasCompletedOnboarding, true);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('hasCompletedOnboarding'), true);

        final reloaded = AppState();
        await Future.delayed(const Duration(milliseconds: 100));
        expect(reloaded.currentScreen, 'home');
      },
    );

    test('updateEntry corrects an entry and persists the change', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));
      state.addDrinkEntry(
        DrinkEntry(
          id: 'correct-me',
          name: 'Coffee',
          icon: 'local_cafe',
          oz: 12.0,
          hydration: 10.0,
          time: DateTime.now(),
          source: 'Quick add',
        ),
      );

      state.updateEntry(
        'correct-me',
        name: 'Decaf coffee',
        oz: 16.0,
        hydration: 14.0,
      );

      final updated = state.entries.single;
      expect(updated.name, 'Decaf coffee');
      expect(updated.oz, 16.0);
      expect(updated.hydration, 14.0);

      state.updateEntry('missing', name: 'Ignored', oz: 1.0, hydration: 1.0);
      expect(state.entries.single.name, 'Decaf coffee');

      await Future.delayed(const Duration(milliseconds: 100));
      final reloaded = AppState();
      await Future.delayed(const Duration(milliseconds: 100));
      final persisted = reloaded.entries.single;
      expect(persisted.name, 'Decaf coffee');
      expect(persisted.oz, 16.0);
      expect(persisted.hydration, 14.0);
    });

    test('togglePermission flips permission state', () async {
      final state = AppState();
      await Future.delayed(const Duration(milliseconds: 50));

      final initialPerm = state.permissions[0]['enabled'];
      state.togglePermission(0);
      expect(state.permissions[0]['enabled'], !initialPerm);
    });
  });
}
