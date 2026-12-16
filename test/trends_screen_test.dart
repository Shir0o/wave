import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/screens/trends_screen.dart';
import 'package:wave/state/app_state.dart';
import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('TrendsScreen Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    void seedEntries(AppState state) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      for (final daysAgo in [4, 3, 2, 1]) {
        state.entries.add(
          DrinkEntry(
            id: 'trend-day-$daysAgo',
            name: 'Water',
            icon: 'water_drop',
            oz: 100.0,
            hydration: 100.0,
            time: today.subtract(Duration(days: daysAgo)),
            source: 'Quick add',
          ),
        );
      }
      state.entries.addAll([
        DrinkEntry(
          id: 'trend-today-water',
          name: 'Water',
          icon: 'water_drop',
          oz: 16.0,
          hydration: 16.0,
          time: now,
          source: 'Quick add',
        ),
        DrinkEntry(
          id: 'trend-today-coffee',
          name: 'Coffee',
          icon: 'local_cafe',
          oz: 12.0,
          hydration: 10.0,
          time: now,
          source: 'AI log',
        ),
        DrinkEntry(
          id: 'trend-today-water-2',
          name: 'Water',
          icon: 'water_drop',
          oz: 8.0,
          hydration: 8.0,
          time: now,
          source: 'Quick add',
        ),
      ]);
    }

    testWidgets('Renders TrendsScreen with proper stats and charts', (
      WidgetTester tester,
    ) async {
      final state = AppState();
      seedEntries(state);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: TrendsScreen()),
        ),
      );

      // Verify headers
      expect(find.text('Trends'), findsOneWidget);
      expect(find.text('STREAK'), findsOneWidget);
      expect(find.text('GOALS HIT'), findsOneWidget);
      expect(find.text('DAILY AVG'), findsOneWidget);
      expect(find.text('BEST DAY'), findsOneWidget);

      // Verify mock streak number
      expect(find.text('4'), findsOneWidget);
      expect(find.text(' days'), findsOneWidget);

      // Verify "This week" chart is present
      expect(find.text('This week'), findsOneWidget);
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
    });

    testWidgets('Weekly chart bars share a common bottom baseline', (
      WidgetTester tester,
    ) async {
      final state = AppState();
      seedEntries(state);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: TrendsScreen()),
        ),
      );
      // Let the mock week data load and the 600ms bar animation finish.
      await tester.pumpAndSettle();

      // Default mock data: Mon/Tue empty, Wed-Sat full, Today partial.
      expect(state.weeklyHydrationData, [
        0.0,
        0.0,
        100.0,
        100.0,
        100.0,
        100.0,
        34.0,
      ]);

      final bars = find.descendant(
        of: find.byType(FractionallySizedBox),
        matching: find.byType(Container),
      );
      expect(bars, findsNWidgets(7));

      final rects = List.generate(7, (i) => tester.getRect(bars.at(i)));

      // Every bar - empty, partial and full - must rest on the same baseline.
      final baseline = rects.first.bottom;
      for (var i = 0; i < rects.length; i++) {
        expect(
          rects[i].bottom,
          moreOrLessEquals(baseline, epsilon: 0.5),
          reason: 'Bar $i must sit on the chart bottom baseline',
        );
      }

      // Height must still reflect the underlying value.
      expect(rects[2].height, greaterThan(rects[6].height)); // full > partial
      expect(rects[6].height, greaterThan(rects[0].height)); // partial > empty
    });
  });
}
