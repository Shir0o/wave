import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/screens/sync_screen.dart';
import 'package:wave/services/mcp/ai_connector.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/widgets/ai_connector_card.dart';

import 'fake_wave_worker.dart';
import 'mock_health.dart';

const _token = testConnectorToken;
const _base = testConnectorBase;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  late FakeWaveWorker worker;
  late AppState state;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    worker = FakeWaveWorker();
    state = AppState(connector: AiConnector(client: worker.client));
  });

  Future<void> openCard(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(18),
              child: AiConnectorCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the toast run out so no timer outlives the test.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('the card is part of Settings and starts off', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: SyncScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('AI CONNECTOR'), findsOneWidget);
    expect(find.text('AI connector'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Connector address'), findsOneWidget);
    expect(find.text('Sync token'), findsOneWidget);
    expect(find.text('Turn on and publish'), findsOneWidget);
    expect(find.text('Publish now'), findsNothing);
    expect(worker.requests, isEmpty);
  });

  testWidgets(
    'turn on publishes, publish now republishes, and turn off erases',
    (tester) async {
      await openCard(tester);
      expect(find.text('Off'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '$_base/mcp');
      await tester.enterText(find.byType(TextField).last, _token);
      await tester.tap(find.text('Turn on and publish'));
      await settle(tester);

      expect(worker.requests, hasLength(1));
      expect(worker.requests.single.method, 'PUT');
      expect(find.text('On'), findsOneWidget);
      expect(find.textContaining('Last published'), findsOneWidget);
      expect(find.text('Publish now'), findsOneWidget);
      expect(find.text('Turn off and erase'), findsOneWidget);

      await tester.tap(find.text('Publish now'));
      await settle(tester);
      expect(worker.requests, hasLength(2));

      await tester.tap(find.text('Turn off and erase'));
      await tester.pumpAndSettle();
      expect(find.text('Turn off and erase?'), findsOneWidget);
      await tester.tap(find.text('Turn off'));
      await settle(tester);

      expect(worker.requests.last.method, 'DELETE');
      expect(worker.snapshot, isNull);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Turn on and publish'), findsOneWidget);
    },
  );

  testWidgets('a bad address or token is explained before anything is sent', (
    tester,
  ) async {
    await openCard(tester);
    await tester.enterText(find.byType(TextField).first, 'http://example.com');
    await tester.enterText(find.byType(TextField).last, _token);
    await tester.tap(find.text('Turn on and publish'));
    await tester.pumpAndSettle();

    expect(find.textContaining('starting with https://'), findsOneWidget);
    expect(worker.requests, isEmpty);
  });

  testWidgets('an unreachable connector shows its error and stays off', (
    tester,
  ) async {
    worker.isOffline = true;
    await openCard(tester);
    await tester.enterText(find.byType(TextField).first, _base);
    await tester.enterText(find.byType(TextField).last, _token);
    await tester.tap(find.text('Turn on and publish'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reach'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
  });
}
