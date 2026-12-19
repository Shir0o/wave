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

    Future<AppState> pump(WidgetTester tester, {bool clear = false}) async {
      final state = AppState();
      await tester.pump();
      if (clear) state.entries.clear();
      return state;
    }

    Future<void> show(WidgetTester tester, AppState state) async {
      await tester.binding.setSurfaceSize(const Size(500, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: TrendsScreen()),
        ),
      );
      await tester.pump();
    }

    testWidgets('renders stat tiles, checkpoint grid and timing sections', (
      tester,
    ) async {
      final state = await pump(tester);
      seedEntries(state);
      await show(tester, state);

      expect(find.text('Trends'), findsOneWidget);
      for (final k in ['STREAK', 'HIT', 'AVG', 'BEST']) {
        expect(find.text(k), findsOneWidget);
      }
      expect(find.text('CHECKPOINTS HIT'), findsOneWidget);
      expect(find.text('USUAL TIME YOU HIT EACH ONE'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      // Daily oz come from the real weekly data.
      for (final v in state.weeklyHydrationData.toSet()) {
        expect(find.text('${v.round()} oz'), findsWidgets);
      }
      expect(find.text('this week'), findsOneWidget);
    });

    testWidgets('shows honest empty state with no data', (tester) async {
      final state = await pump(tester, clear: true);
      await show(tester, state);

      expect(find.text('0/28'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(state.milestoneCount));
      expect(find.textContaining('min late'), findsNothing);
      expect(find.textContaining('On time'), findsNothing);
      expect(find.textContaining('slips most'), findsNothing);
      expect(find.text(state.hydrationInsight), findsOneWidget);
    });

    testWidgets(
      'reports usual hit time, lateness and the slipping checkpoint',
      (tester) async {
        final state = await pump(tester, clear: true);
        final now = DateTime.now();
        final yesterday = DateTime(now.year, now.month, now.day - 1);
        final target0 = state.milestoneTargetMinutes[0];
        final target1 = state.milestoneTargetMinutes[1];
        void drink(String id, int minutes, double oz) {
          state.entries.add(
            DrinkEntry(
              id: id,
              name: 'Water',
              icon: 'water_drop',
              oz: oz,
              hydration: oz,
              time: yesterday.add(Duration(minutes: minutes)),
              source: 'Quick add',
            ),
          );
        }

        drink('a', target0, state.milestoneSizeOz); // on time
        drink('b', target1 + 40, state.milestoneSizeOz); // 40 min late
        await show(tester, state);

        expect(find.text('On time'), findsOneWidget);
        expect(find.text('40 min late'), findsOneWidget);
        expect(find.text('—'), findsNWidgets(state.milestoneCount - 2));
        expect(
          find.text(
            'The ${state.milestoneThresholdsOz[1].round()} oz checkpoint slips '
            'most — it usually lands 40 min late.',
          ),
          findsOneWidget,
        );
        expect(find.text('2/28'), findsOneWidget);
      },
    );
  });
}
