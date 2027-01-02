import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/main.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/services/mcp/ai_connector.dart';
import 'package:wave/state/app_state.dart';

import 'fake_wave_worker.dart';
import 'mock_health.dart';

const _token = testConnectorToken;
const _base = testConnectorBase;

DrinkEntry _drink({
  required String id,
  required double oz,
  required double hydration,
  required DateTime time,
  String name = 'Water',
  String source = 'Quick add',
}) => DrinkEntry(
  id: id,
  name: name,
  icon: 'water_drop',
  oz: oz,
  hydration: hydration,
  time: time,
  source: source,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  late FakeWaveWorker worker;
  late AiConnector connector;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    worker = FakeWaveWorker();
    connector = AiConnector(client: worker.client);
  });

  AiConnectorSettings settings([String url = _base]) =>
      AiConnectorSettings.parse(url, _token);

  Future<AppState> appState() async {
    final state = AppState(connector: connector);
    await Future<void>.value();
    await Future<void>.value();
    return state;
  }

  group('settings', () {
    test('accept the address with or without /mcp', () {
      for (final url in [_base, ' $_base/ ', '$_base/mcp', '$_base/mcp/']) {
        expect('${settings(url).baseUrl}', _base);
      }
    });

    test('refuse anything that could send the token somewhere else', () {
      for (final url in [
        '',
        'wave.example.com',
        'http://wave.example.com',
        'https://user@wave.example.com',
        'https://wave.example.com/other',
        'https://wave.example.com?x=1',
        'https://wave.example.com#frag',
      ]) {
        expect(
          () => settings(url),
          throwsA(isA<AiConnectorException>()),
          reason: url,
        );
      }
      expect(
        () => AiConnectorSettings.parse(_base, 'short'),
        throwsA(isA<AiConnectorException>()),
      );
    });
  });

  test('is off, and sends nothing, until it is turned on', () async {
    expect(await connector.settings(), isNull);
    expect(
      await connector.publishIfChanged(goalOz: 100, entries: const []),
      isNull,
    );
    await expectLater(
      connector.publish(goalOz: 100, entries: const []),
      throwsA(isA<AiConnectorException>()),
    );
    expect(worker.requests, isEmpty);
  });

  test(
    'publishes hydration totals only, without Health Connect or names',
    () async {
      final entries = [
        _drink(
          id: 'coffee',
          name: 'Coffee',
          oz: 12,
          hydration: 10,
          time: DateTime(2026, 3, 1, 8, 10),
        ),
        _drink(
          id: 'water',
          oz: 16,
          hydration: 16,
          time: DateTime(2026, 3, 1, 20, 45),
        ),
        _drink(
          id: 'hc',
          oz: 12,
          hydration: 12,
          time: DateTime(2026, 3, 1, 12),
          source: 'Health Connect',
        ),
      ];

      final publication = await connector.turnOn(
        settings(),
        goalOz: 100,
        entries: entries,
      );

      expect(publication.days, 1);
      expect(worker.snapshot, {
        'goal_oz': 100.0,
        'days': [
          {
            'date': '2026-03-01',
            'oz': 26.0,
            'drinks': 2,
            'first': '08:10',
            'last': '20:45',
          },
        ],
      });
      final body = worker.requests.single.body;
      for (final forbidden in [
        'Coffee',
        'Health Connect',
        'source',
        'name',
        'steps',
        'weight',
        'caffeine',
      ]) {
        expect(body, isNot(contains(forbidden)), reason: forbidden);
      }
      expect(await connector.settings(), isNotNull);
      expect((await connector.lastPublication())!.days, 1);
    },
  );

  test(
    'a drink at 23:59 and one at 00:01 land on different local days',
    () async {
      await connector.turnOn(
        settings(),
        goalOz: 100,
        entries: [
          _drink(
            id: 'late',
            oz: 8,
            hydration: 8,
            time: DateTime(2026, 3, 1, 23, 59),
          ),
          _drink(
            id: 'early',
            oz: 6,
            hydration: 6,
            time: DateTime(2026, 3, 2, 0, 1),
          ),
        ],
      );

      expect(worker.snapshot!['days'], [
        {
          'date': '2026-03-01',
          'oz': 8.0,
          'drinks': 1,
          'first': '23:59',
          'last': '23:59',
        },
        {
          'date': '2026-03-02',
          'oz': 6.0,
          'drinks': 1,
          'first': '00:01',
          'last': '00:01',
        },
      ]);
    },
  );

  test('publishIfChanged sends only when the totals differ', () async {
    final entries = [
      _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
    ];
    await connector.turnOn(settings(), goalOz: 100, entries: entries);
    worker.requests.clear();

    expect(
      await connector.publishIfChanged(goalOz: 100, entries: entries),
      isNull,
    );
    expect(worker.requests, isEmpty);

    entries.add(
      _drink(id: 'two', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 10)),
    );
    expect(
      await connector.publishIfChanged(goalOz: 100, entries: entries),
      isNotNull,
    );
    expect(worker.requests, hasLength(1));
    expect(worker.snapshot!['days'], [
      {
        'date': '2026-03-01',
        'oz': 16.0,
        'drinks': 2,
        'first': '09:00',
        'last': '10:00',
      },
    ]);

    // The manual button always publishes.
    await connector.publish(goalOz: 120, entries: entries);
    expect(worker.requests, hasLength(2));
    expect(worker.snapshot!['goal_oz'], 120.0);
  });

  test(
    'stays off when the first publish fails, and never follows redirects',
    () async {
      worker.answer = http.Response(
        '',
        302,
        headers: {'location': 'https://elsewhere.example.com/sync'},
      );
      await expectLater(
        connector.turnOn(settings(), goalOz: 100, entries: const []),
        throwsA(
          isA<AiConnectorException>().having(
            (error) => error.message,
            'message',
            contains('302'),
          ),
        ),
      );
      expect(await connector.settings(), isNull);
      expect(worker.requests.single.url.host, 'wave.example.com');

      worker.answer = null;
      worker.isOffline = true;
      await expectLater(
        connector.turnOn(settings(), goalOz: 100, entries: const []),
        throwsA(
          isA<AiConnectorException>().having(
            (error) => error.message,
            'message',
            contains('Could not reach'),
          ),
        ),
      );
    },
  );

  test('turnOff keeps settings when unreachable, unless forced', () async {
    await connector.turnOn(settings(), goalOz: 100, entries: const []);
    worker.isOffline = true;

    await expectLater(
      connector.turnOff(),
      throwsA(isA<AiConnectorException>()),
    );
    expect(await connector.settings(), isNotNull);

    expect(await connector.turnOff(evenIfUnreachable: true), isFalse);
    expect(await connector.settings(), isNull);
  });

  test(
    'the background path sends nothing while the connector is off',
    () async {
      final state = await appState();
      state.entries.add(
        _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
      );

      await state.publishAiConnectorOnBackground();

      expect(worker.requests, isEmpty);
      expect(state.aiConnectorError, isNull);
    },
  );

  test(
    'going to the background twice with no new drink sends one request',
    () async {
      final state = await appState();
      state.entries.add(
        _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
      );
      await state.turnOnAiConnector(settings());
      worker.requests.clear();
      state.entries.add(
        _drink(id: 'two', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 10)),
      );

      await Future.wait([
        state.publishAiConnectorOnBackground(),
        state.publishAiConnectorOnBackground(),
      ]);
      await state.publishAiConnectorOnBackground();

      expect(worker.requests, hasLength(1));
      expect(worker.snapshot!['days'], [
        {
          'date': '2026-03-01',
          'oz': 16.0,
          'drinks': 2,
          'first': '09:00',
          'last': '10:00',
        },
      ]);
    },
  );

  test('editing or deleting a drink changes the next request', () async {
    final state = await appState();
    state.entries.add(
      _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
    );
    await state.turnOnAiConnector(settings());
    worker.requests.clear();

    state.updateEntry('one', name: 'Water', oz: 12, hydration: 10);
    await state.publishAiConnectorOnBackground();
    expect(worker.requests, hasLength(1));
    expect((worker.snapshot!['days'] as List).single['oz'], 10.0);

    worker.requests.clear();
    state.removeEntry('one');
    await state.publishAiConnectorOnBackground();
    expect(worker.requests, hasLength(1));
    expect(worker.snapshot!['days'], isEmpty);
  });

  test(
    'a background failure shows on the card state and keeps the log',
    () async {
      final state = await appState();
      state.entries.add(
        _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
      );
      await state.turnOnAiConnector(settings());
      worker.isOffline = true;
      state.entries.add(
        _drink(id: 'two', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 10)),
      );

      await state.publishAiConnectorOnBackground();

      expect(state.aiConnectorError, contains('Could not reach'));
      expect(state.entries, hasLength(2));

      worker.isOffline = false;
      await state.publishAiConnectorOnBackground();
      expect(state.aiConnectorError, isNull);
      expect((worker.snapshot!['days'] as List).single['oz'], 16.0);
    },
  );

  testWidgets('going to the background sends the publish', (tester) async {
    final state = AppState(connector: connector);
    state.entries.add(
      _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
    );
    await state.turnOnAiConnector(settings());
    worker.requests.clear();
    state.entries.add(
      _drink(id: 'two', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 10)),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: MainNavigationWrapper()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(milliseconds: 100));

    expect(worker.requests, hasLength(1));
    expect(worker.requests.single.method, 'PUT');
  });

  test('exportData never includes the connector address or token', () async {
    final state = await appState();
    await state.turnOnAiConnector(settings());
    final exported = state.exportDataJson();
    expect(exported, isNot(contains('wave.example.com')));
    expect(exported, isNot(contains(_token)));
    expect(exported, isNot(contains('connector')));
  });

  test(
    'deleteAllData sends the erase and removes the address and token',
    () async {
      final state = await appState();
      state.entries.add(
        _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
      );
      await state.turnOnAiConnector(settings());
      worker.requests.clear();

      await state.deleteAllData();

      expect(worker.requests.single.method, 'DELETE');
      expect(worker.snapshot, isNull);
      expect(await connector.settings(), isNull);
      expect(state.entries, isEmpty);
      expect(state.toastMessage, 'All data deleted');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test(
    'deleteAllData still clears the phone when the Worker is unreachable',
    () async {
      final state = await appState();
      state.entries.add(
        _drink(id: 'one', oz: 8, hydration: 8, time: DateTime(2026, 3, 1, 9)),
      );
      await state.turnOnAiConnector(settings());
      worker.isOffline = true;

      await state.deleteAllData();

      expect(await connector.settings(), isNull);
      expect(state.entries, isEmpty);
      expect(state.hasCompletedOnboarding, false);
      expect(state.aiConnectorError, isNull);
      expect(state.toastMessage, contains('could not be reached'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test('the main Android manifest declares INTERNET', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
  });
}
