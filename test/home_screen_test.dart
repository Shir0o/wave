import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/screens/home_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/utils/milestones.dart' as ms;
import 'package:wave/widgets/wave_painter.dart';
import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  testWidgets('Hero wave fills the screen width instead of collapsing to 0', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({'loggingMode': 'everyDrink'});
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final wavePaint = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is WavePainter,
    );

    expect(tester.getSize(wavePaint), const Size(800, 398));
  });

  testWidgets('Tapping a logged drink opens the edit dialog and saves', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'hasCompletedOnboarding': true,
      'loggingMode': 'everyDrink',
    });
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState();
    state.addDrinkEntry(
      DrinkEntry(
        id: 'edit-entry',
        name: 'Matcha',
        icon: 'local_cafe',
        oz: 8.0,
        hydration: 7.0,
        time: DateTime.now(),
        source: 'Quick add',
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final entryFinder = find.text('Matcha');
    await tester.ensureVisible(entryFinder);
    await tester.pump();
    await tester.tap(entryFinder);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Edit drink'), findsOneWidget);
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(0), 'Green tea');
    await tester.enterText(fields.at(1), '10');
    await tester.enterText(fields.at(2), '9');

    final saveFinder = find.text('Save');
    await tester.ensureVisible(saveFinder);
    await tester.tap(saveFinder);
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.entries.single.name, 'Green tea');
    expect(state.entries.single.oz, 10.0);
    expect(state.entries.single.hydration, 9.0);
    expect(find.text('Green tea'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Edit dialog validates input and Cancel leaves the entry as is', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'hasCompletedOnboarding': true,
      'loggingMode': 'everyDrink',
    });
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final state = AppState();
    state.addDrinkEntry(
      DrinkEntry(
        id: 'cancel-entry',
        name: 'Matcha',
        icon: 'local_cafe',
        oz: 8.0,
        hydration: 7.0,
        time: DateTime.now(),
        source: 'Quick add',
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final entryFinder = find.text('Matcha');
    await tester.ensureVisible(entryFinder);
    await tester.pump();
    await tester.tap(entryFinder);
    await tester.pump(const Duration(milliseconds: 300));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '');
    await tester.enterText(fields.at(1), '0');
    await tester.enterText(fields.at(2), '-1');
    final saveFinder = find.text('Save');
    await tester.ensureVisible(saveFinder);
    await tester.tap(saveFinder);
    await tester.pump();

    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Enter a volume above 0'), findsOneWidget);
    expect(find.text('Enter hydration 0 or more'), findsOneWidget);

    final cancelFinder = find.text('Cancel');
    await tester.ensureVisible(cancelFinder);
    await tester.tap(cancelFinder);
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.entries.single.name, 'Matcha');
    expect(state.entries.single.oz, 8.0);
    expect(state.entries.single.hydration, 7.0);
    expect(find.text('Edit drink'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
  });

  Future<AppState> pumpToday(
    WidgetTester tester, {
    double goal = 100,
    bool dark = false,
  }) async {
    SharedPreferences.setMockInitialValues({
      'hasCompletedOnboarding': true,
      'goalOz': goal,
      'isDarkTheme': dark,
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return state;
  }

  group('extra water for steps', () {
    tearDown(mockPlatformChannels);

    for (final size in [const Size(390, 844), const Size(320, 568)]) {
      for (final mode in ['milestones', 'everyDrink']) {
        testWidgets('shows apart from the goal ($mode, $size)', (tester) async {
          mockHealthReadings(steps: 1050);
          SharedPreferences.setMockInitialValues({
            ...connectedPrefs(activity: true),
            'loggingMode': mode,
          });
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final state = AppState();
          await tester.pumpWidget(
            ChangeNotifierProvider<AppState>.value(
              value: state,
              child: const MaterialApp(home: HomeScreen()),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          await state.syncNow(silent: true);
          await tester.pump(const Duration(seconds: 1));

          expect(find.text('+4 oz for 1,000 steps today'), findsOneWidget);
          if (mode == 'milestones') {
            expect(find.text('Goal 128 oz'), findsOneWidget);
            expect(find.text('of 128 oz'), findsOneWidget);
            expect(find.text('I finished 32 oz'), findsOneWidget);
          } else {
            expect(find.text('0 of 128 fl oz'), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('Milestone Today screen', () {
    testWidgets('shows empty state with real values', (tester) async {
      await pumpToday(tester);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Goal 100 oz'), findsOneWidget);
      expect(find.text('0 oz'), findsOneWidget);
      expect(find.text('of 100 oz'), findsOneWidget);
      expect(find.text('0 of 4 milestones'), findsOneWidget);
      expect(find.text('Next: finish 25 oz, then tap once.'), findsOneWidget);
      expect(find.text('I finished 25 oz'), findsOneWidget);
      expect(find.text('CHECKPOINTS'), findsOneWidget);
      expect(find.textContaining('Up next · by '), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.byKey(const ValueKey('segment-empty')), findsNWidgets(4));
      expect(find.text("Today's drinks"), findsNothing);
    });

    testWidgets('tapping the big button logs one milestone', (tester) async {
      final state = await pumpToday(tester);
      await tester.tap(find.text('I finished 25 oz'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.milestonesDone, 1);
      expect(find.text('1 of 4 milestones'), findsOneWidget);
      // Total, checkpoint row, and the logged drink entry in Today's drinks.
      expect(find.text('25 oz'), findsNWidgets(3));
      expect(find.text("Today's drinks"), findsOneWidget);
      expect(find.byKey(const ValueKey('segment-filled')), findsOneWidget);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('completing all milestones disables the button', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      for (var i = 0; i < 4; i++) {
        state.logMilestone();
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('All milestones hit'), findsOneWidget);
      expect(find.text('Goal reached. Nice work.'), findsOneWidget);
      expect(find.text('4 of 4 milestones'), findsOneWidget);
      final button = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('All milestones hit'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button.onPressed, isNull);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Undo last is disabled until a milestone is logged', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      TextButton undo() => tester.widget<TextButton>(
        find.ancestor(
          of: find.text('Undo last'),
          matching: find.byType(TextButton),
        ),
      );
      expect(undo().onPressed, isNull);
      state.logMilestone();
      await tester.pump(const Duration(milliseconds: 200));
      expect(undo().onPressed, isNotNull);
      await tester.tap(find.text('Undo last'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.milestonesDone, 0);
      expect(find.text('0 of 4 milestones'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('goal chip opens setup', (tester) async {
      final state = await pumpToday(tester);
      await tester.tap(find.text('Goal 100 oz'));
      await tester.pump();
      expect(state.currentScreen, 'setup');
    });

    testWidgets('logs an exact amount toward the next checkpoint', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      await tester.ensureVisible(find.text('Log an exact amount'));
      await tester.tap(find.text('Log an exact amount'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '10');
      await tester.tap(find.text('Log'));
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.entries.single.oz, 10.0);
      expect(state.entries.single.hydration, 10.0);
      expect(state.milestonesDone, 0);
      expect(find.textContaining('Exact amount'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('exact amount rejects bad input and Cancel logs nothing', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      await tester.ensureVisible(find.text('Log an exact amount'));
      await tester.tap(find.text('Log an exact amount'));
      await tester.pump(const Duration(milliseconds: 300));

      for (final bad in ['', '0', '201', 'NaN']) {
        await tester.enterText(find.byType(TextFormField), bad);
        await tester.tap(find.text('Log'));
        await tester.pump();
        expect(find.text('Enter 1 to 200 oz'), findsOneWidget);
      }

      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AlertDialog), findsNothing);
      expect(state.entries, isEmpty);
    });

    testWidgets('drinks from the old smart log keep their labels', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      state.addDrinkEntry(
        DrinkEntry(
          id: 'old-smart-log',
          name: 'Sparkling water',
          icon: 'bubble_chart',
          oz: 17.0,
          hydration: 17.0,
          time: DateTime.now(),
          source: 'AI log',
          batch: 2,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Sparkling water'), findsOneWidget);
      expect(find.textContaining('AI log'), findsOneWidget);
      expect(find.byIcon(Icons.bubble_chart_rounded), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('respects milestone count and renders in dark mode', (
      tester,
    ) async {
      final state = await pumpToday(tester, goal: 96, dark: true);
      state.setMilestoneCount(3);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('0 of 3 milestones'), findsOneWidget);
      expect(find.text('I finished 32 oz'), findsOneWidget);
      expect(find.byKey(const ValueKey('segment-empty')), findsNWidgets(3));
    });

    testWidgets('every-drink mode keeps the drink list', (tester) async {
      final state = await pumpToday(tester);
      state.setLoggingMode(ms.LoggingMode.everyDrink);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text("Today's drinks"), findsOneWidget);
      expect(find.text('I finished 25 oz'), findsNothing);
    });

    testWidgets('lists today drinks and edits an entry in place', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      state.addDrinkEntry(
        DrinkEntry(
          id: 'milestone-edit',
          name: 'Matcha',
          icon: 'local_cafe',
          oz: 8.0,
          hydration: 7.0,
          time: DateTime.now(),
          source: 'Quick add',
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text("Today's drinks"), findsOneWidget);
      final entryFinder = find.text('Matcha');
      await tester.ensureVisible(entryFinder);
      await tester.pump();
      await tester.tap(entryFinder);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Edit drink'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Green tea');
      await tester.enterText(fields.at(1), '10');
      await tester.enterText(fields.at(2), '9');
      final saveFinder = find.text('Save');
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pump(const Duration(milliseconds: 300));

      expect(state.entries.single.name, 'Green tea');
      expect(state.entries.single.oz, 10.0);
      expect(state.entries.single.hydration, 9.0);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('deletes a logged drink by swiping in milestone mode', (
      tester,
    ) async {
      final state = await pumpToday(tester);
      state.addDrinkEntry(
        DrinkEntry(
          id: 'milestone-delete',
          name: 'Matcha',
          icon: 'local_cafe',
          oz: 8.0,
          hydration: 7.0,
          time: DateTime.now(),
          source: 'Quick add',
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final entryFinder = find.text('Matcha');
      await tester.ensureVisible(entryFinder);
      await tester.pump();
      await tester.drag(
        find.byKey(const Key('milestone-delete')),
        const Offset(-500.0, 0.0),
      );
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(state.entries, isEmpty);
      expect(find.text('Matcha'), findsNothing);
    });
  });
}
