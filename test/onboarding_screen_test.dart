import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/screens/onboarding_screen.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('OnboardingScreen Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'Renders onboarding screen, allows goal adjustments, and finishes',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = AppState();

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(home: OnboardingScreen()),
          ),
        );

        // Verify page text
        expect(find.text('Ride your hydration wave.'), findsOneWidget);
        expect(find.text('DAILY GOAL'), findsOneWidget);
        expect(find.text('100 oz'), findsOneWidget);

        // Find the add (plus) button and click it
        final plusFinder = find.byIcon(Icons.add);
        expect(plusFinder, findsOneWidget);
        await tester.tap(plusFinder);
        await tester.pump();

        expect(state.onbGoal, 104.0);
        expect(find.text('104 oz'), findsOneWidget);

        // Find the remove (minus) button and click it
        final minusFinder = find.byIcon(Icons.remove);
        expect(minusFinder, findsOneWidget);
        await tester.tap(minusFinder);
        await tester.pump();

        expect(state.onbGoal, 100.0);
        expect(find.text('100 oz'), findsOneWidget);

        // Verify switch defaults off and toggles opt-in/out
        final switchFinder = find.byType(Switch);
        expect(switchFinder, findsOneWidget);
        expect(state.healthConnectConnected, false);
        await tester.tap(switchFinder);
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, true);
        await tester.tap(switchFinder);
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, false);

        // Find 'Dive in' and tap it
        final diveInFinder = find.text('Dive in');
        expect(diveInFinder, findsOneWidget);
        await tester.tap(diveInFinder);

        // finishOnboarding triggers showToast with a 1900ms timer
        // We must pump 2 seconds to clear the pending timer.
        await tester.pump(const Duration(seconds: 2));

        expect(state.currentScreen, 'home');
        expect(state.goalOz, 100.0);
        expect(state.healthConnectConnected, false);
      },
    );

    testWidgets(
      'Dive in renders as a full-height gradient pill and stays tappable',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = AppState();
        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(home: OnboardingScreen()),
          ),
        );

        final diveInInk = find.ancestor(
          of: find.text('Dive in'),
          matching: find.byType(Ink),
        );
        expect(diveInInk, findsOneWidget);
        expect(tester.getSize(diveInInk).height, greaterThanOrEqualTo(50));

        await tester.tap(find.text('Dive in'));
        await tester.pump(const Duration(seconds: 2));

        expect(state.currentScreen, 'home');
      },
    );

    testWidgets('Opens Privacy Policy and Notice at Collection link', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );

      final linkFinder = find.text('Privacy Policy & Notice at Collection');
      expect(linkFinder, findsOneWidget);
      await tester.tap(linkFinder);
      await tester.pumpAndSettle();
      expect(find.text('Privacy Policy'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Ride your hydration wave.'), findsOneWidget);
    });

    testWidgets('Checkpoint selector shows N × size and updates state', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: OnboardingScreen()),
        ),
      );
      expect(
        find.text('Tap once at each big checkpoint. No need to log every sip.'),
        findsOneWidget,
      );
      expect(
        find.text(
          "Most adults land between 75 and 125 oz. Go higher if you're active or it's hot.",
        ),
        findsOneWidget,
      );
      expect(find.text('4 × 25 oz'), findsOneWidget);
      await tester.tap(find.text('2×'));
      await tester.pump();
      expect(state.milestoneCount, 2);
      expect(find.text('2 × 50 oz'), findsOneWidget);
      await tester.tap(find.text('3×'));
      await tester.pump();
      expect(find.text('3 × 33 oz'), findsOneWidget);
    });
  });
}
