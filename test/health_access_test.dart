import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/main.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

const _readWater = 'WATER read';
const _writeWater = 'WATER write';
const _caffeine = 'DIETARY_CAFFEINE write';
const _steps = 'STEPS read';
const _weight = 'WEIGHT read';
const _everything = [_readWater, _writeWater, _caffeine, _steps, _weight];

Future<AppState> _launch() async {
  final state = AppState();
  await _settle();
  return state;
}

Future<void> _settle() => Future.delayed(const Duration(milliseconds: 100));

List<bool> _switches(AppState state) => [
  for (var i = 0; i < state.permissions.length; i++) state.isPermissionOn(i),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('setup', () {
    test('the switch asks once for everything, Dive in does not', () async {
      final health = FakeHealth(picks: {_readWater, _writeWater});
      final state = await _launch();
      expect(health.requests, isEmpty);

      await state.toggleHealthConnect();
      expect(health.requests, [_everything]);
      expect(state.healthConnectConnected, true);

      await state.finishOnboarding();
      await _settle();
      expect(health.requests, hasLength(1));
      expect(_switches(state), [true, true, false, false, false]);

      // Opening the app again asks for nothing either.
      final reopened = await _launch();
      expect(health.requests, hasLength(1));
      expect(reopened.healthConnectConnected, true);
      expect(_switches(reopened), [true, true, false, false, false]);
    });

    test('declining leaves it off and Dive in does not ask again', () async {
      final health = FakeHealth();
      final state = await _launch();

      await state.toggleHealthConnect();
      expect(state.healthConnectConnected, false);
      expect(state.toastMessage, contains('Not allowed'));

      await state.finishOnboarding();
      await _settle();
      expect(health.requests, hasLength(1));
      expect(state.healthConnectConnected, false);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('healthConnectConnected'), false);
    });

    test('Dive in with the switch off never asks', () async {
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      await state.finishOnboarding();
      await _settle();
      expect(health.requests, isEmpty);
      expect(state.healthConnectConnected, false);
    });

    test('a second tap while the request is open is ignored', () async {
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      await Future.wait([
        state.toggleHealthConnect(),
        state.toggleHealthConnect(),
      ]);
      expect(health.requests, hasLength(1));
      expect(state.healthConnectConnected, true);
    });

    test('a request that cannot open leaves it off', () async {
      final health = FakeHealth()..failsToAsk = true;
      final state = await _launch();
      await state.toggleHealthConnect();
      expect(health.requests, isEmpty);
      expect(state.healthConnectConnected, false);
      expect(state.toastMessage, 'Health Connect unavailable');
    });

    testWidgets('the switch goes back off and says why', (tester) async {
      final health = FakeHealth();
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppState(),
          child: const WaveApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byType(Switch));
      await tester.pump(const Duration(milliseconds: 300));
      expect(health.requests, hasLength(1));
      expect(tester.widget<Switch>(find.byType(Switch)).value, false);
      expect(find.textContaining('Not allowed'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('Not allowed'), findsNothing);
    });
  });

  group('Settings', () {
    test('turning on several permissions asks once', () async {
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      for (var i = 0; i < 5; i++) {
        if (!state.isPermissionOn(i)) await state.togglePermission(i);
      }
      expect(health.requests, [_everything]);
      expect(_switches(state), everyElement(true));
      expect(state.healthConnectConnected, true);
    });

    test('a permission that was left out is asked for on its own', () async {
      final health = FakeHealth(picks: {_writeWater});
      final state = await _launch();
      await state.toggleHealthConnect();

      await state.togglePermission(3);
      expect(health.requests.last, [_steps]);
      expect(_switches(state), [false, true, false, false, false]);
      expect(state.toastMessage, contains('Not allowed'));

      health.picks = {_steps};
      await state.togglePermission(3);
      expect(health.requests, hasLength(3));
      expect(_switches(state), [false, true, false, true, false]);
    });

    test('access already granted is not asked for again', () async {
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      await state.toggleHealthConnect();

      await state.togglePermission(4);
      expect(_switches(state), [true, true, true, true, false]);
      await state.togglePermission(4);
      expect(_switches(state), everyElement(true));

      // Reconnecting keeps what was switched off in Wave off.
      await state.togglePermission(4);
      await state.toggleHealthConnect();
      expect(_switches(state), everyElement(false));
      await state.toggleHealthConnect();
      expect(_switches(state), [true, true, true, true, false]);
      expect(health.requests, hasLength(1));
    });

    test('one permission can be turned on while disconnected', () async {
      final health = FakeHealth()..granted.addAll(_everything);
      final state = await _launch();
      await state.togglePermission(1);
      expect(health.requests, isEmpty);
      expect(state.healthConnectConnected, true);
      expect(_switches(state), [false, true, false, false, false]);
    });

    test('turning the last permission off disconnects', () async {
      FakeHealth(picks: {_writeWater});
      final state = await _launch();
      await state.toggleHealthConnect();
      await state.togglePermission(1);
      expect(state.healthConnectConnected, false);
    });

    test('an app marked connected without access is corrected', () async {
      SharedPreferences.setMockInitialValues({
        'hasCompletedOnboarding': true,
        'healthConnectConnected': true,
      });
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      expect(state.healthConnectConnected, false);
      expect(health.requests, isEmpty);
    });

    test('access removed in Health Connect turns the switches off', () async {
      final health = FakeHealth(picks: _everything.toSet());
      final state = await _launch();
      await state.toggleHealthConnect();
      await _settle();

      health.granted.remove(_steps);
      await state.syncNow();
      expect(_switches(state), [true, true, true, false, true]);

      health.granted.clear();
      await state.syncNow();
      expect(state.healthConnectConnected, false);
      expect(state.toastMessage, 'Health Connect access is off');
      expect(health.requests, hasLength(1));
    });
  });

  group('iPhone, where read access is not disclosed', () {
    test('undisclosed read access is not reported as denied', () async {
      final health = FakeHealth(picks: {_writeWater}, hidesReads: true);
      final state = await _launch();
      await state.toggleHealthConnect();
      expect(health.requests, [_everything]);
      expect(state.healthConnectConnected, true);
      // Only write access, which Apple does disclose, can read as declined.
      expect(_switches(state), [true, true, false, true, true]);

      await state.syncNow();
      expect(_switches(state), [true, true, false, true, true]);
    });

    test('a request that fails leaves it off', () async {
      FakeHealth(hidesReads: true).failsToAsk = true;
      final state = await _launch();
      await state.toggleHealthConnect();
      expect(state.healthConnectConnected, false);
    });
  });
}
