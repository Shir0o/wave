import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/screens/privacy_screen.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  testWidgets(
    'PrivacyScreen renders policy sections and Notice at Collection',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: PrivacyScreen()),
        ),
      );

      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Notice at Collection'), findsOneWidget);
      expect(find.text('How we use data'), findsOneWidget);
      expect(find.textContaining('encrypted at rest'), findsOneWidget);
      expect(find.text('Your rights'), findsOneWidget);
      expect(find.text('Storage and retention'), findsOneWidget);
      expect(
        find.textContaining('directly from Settings → Data & Privacy'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'already written to Health Connect or Apple Health',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('github.com/Shir0o/wave/issues'),
        findsNothing,
      );
      await tester.scrollUntilVisible(find.text('Contact'), 200);
      expect(
        find.textContaining('github.com/Shir0o/wave/security/advisories/new'),
        findsOneWidget,
      );
      expect(find.textContaining('Tony Wang (Shir0o)'), findsOneWidget);
      expect(find.textContaining('yilongwang05@gmail.com'), findsOneWidget);
      expect(
        find.textContaining('plaintext JSON and are not encrypted'),
        findsOneWidget,
      );
      expect(find.textContaining('correct'), findsWidgets);
      expect(find.text('Contact'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Optional AI connector'), 200);
      expect(find.text('Optional AI connector'), findsOneWidget);
      expect(
        find.textContaining(
          'Drink names, caffeine, steps, body weight, and Health Connect '
          'entries are never sent',
        ),
        findsOneWidget,
      );

      final policyFile = File('PRIVACY.md').readAsStringSync();
      expect(policyFile, contains('Tony Wang (Shir0o)'));
      expect(policyFile, contains('yilongwang05@gmail.com'));
      expect(policyFile, contains('plaintext JSON and are not encrypted'));
      expect(policyFile, contains('60 seconds'));
      expect(policyFile, contains('## Optional AI Connector'));
      expect(policyFile, contains('off by default'));
      expect(policyFile, contains('Turn off and erase'));
    },
  );

  testWidgets('PrivacyScreen back button pops the route', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                ),
                child: const Text('Open policy'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open policy'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyScreen), findsNothing);
  });

  testWidgets('PrivacyScreen back button is a 44px target', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PrivacyScreen()),
      ),
    );
    final size = tester.getSize(find.byTooltip('Back'));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });
}
