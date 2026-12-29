import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/main.dart';
import 'package:wave/screens/setup_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/utils/milestones.dart' as ms;

import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  Future<AppState> pump(
    WidgetTester tester, {
    Map<String, Object> prefs = const {
      'hasCompletedOnboarding': true,
      'goalOz': 128.0,
    },
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = AppState();
    // Let AppState finish loading prefs before the screen reads the goal.
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: SizedBox()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: SetupScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return state;
  }

  testWidgets('shows options with sizes computed from the goal', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('How do you want to log?'), findsOneWidget);
    expect(find.text('Quarters'), findsOneWidget);
    expect(find.text('32 oz'), findsOneWidget);
    expect(find.text('43 oz'), findsOneWidget);
    expect(find.text('64 oz'), findsOneWidget);
    expect(find.text('Exact'), findsOneWidget);
    expect(find.textContaining('A 32 oz bottle refilled 4 times'), findsOne);
  });

  testWidgets('editing the goal recomputes sizes', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), '100');
    await tester.pump();
    expect(find.text('25 oz'), findsOneWidget);
    expect(find.text('33 oz'), findsOneWidget);
    expect(find.text('50 oz'), findsOneWidget);
  });

  testWidgets('Save applies goal and milestone count, then returns home', (
    tester,
  ) async {
    final state = await pump(tester);
    state.navigateTo('setup');
    await tester.enterText(find.byType(TextField), '96');
    await tester.tap(find.text('Thirds'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(state.goalOz, 96);
    expect(state.milestoneCount, 3);
    expect(state.loggingMode, ms.LoggingMode.milestones);
    expect(state.currentScreen, 'home');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('shows my own goal, with steps and weight as suggestions', (
    tester,
  ) async {
    mockHealthReadings(steps: 1050, weightKg: 72.6);
    addTearDown(mockPlatformChannels);
    final state = await pump(
      tester,
      prefs: connectedPrefs(activity: true, weight: true),
    );
    await state.syncNow(silent: true);
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '128');
    expect(
      find.text('+4 oz for 1,000 steps today, on top of this goal.'),
      findsOneWidget,
    );
    expect(
      find.text('Your weight suggests about 80 oz a day.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Use 80 oz'));
    await tester.pump();
    expect(field.controller!.text, '80');
    expect(find.text('Use 80 oz'), findsNothing);
    expect(state.goalOz, 128); // nothing changes until Save
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(state.goalOz, 80);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Every drink switches logging mode', (tester) async {
    final state = await pump(tester);
    await tester.tap(find.text('Every drink'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(state.loggingMode, ms.LoggingMode.everyDrink);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('invalid goal disables Save; Back leaves settings untouched', (
    tester,
  ) async {
    final state = await pump(tester);
    state.navigateTo('setup');
    await tester.enterText(find.byType(TextField), '10');
    await tester.pump();
    final save = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(save.onPressed, isNull);
    await tester.tap(find.text('Back to Today'));
    await tester.pump();
    expect(state.currentScreen, 'home');
    expect(state.goalOz, 128);
  });

  testWidgets('shell routes the setup screen and labels the tab Today', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'hasCompletedOnboarding': true});
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: MainNavigationWrapper()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Home'), findsNothing);
    expect(find.text('Today'), findsWidgets);
    state.navigateTo('setup');
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SetupScreen), findsOneWidget);
  });
}
