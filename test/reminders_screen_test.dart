import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/screens/reminders_screen.dart';
import 'package:wave/state/app_state.dart';
import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  Future<AppState> pumpScreen(WidgetTester tester) async {
    final state = AppState();
    await tester.pump();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: RemindersScreen()),
      ),
    );
    await tester.pump();
    return state;
  }

  group('RemindersScreen Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('shows honest banner and checkpoint targets', (tester) async {
      final state = await pumpScreen(tester);

      expect(find.text('Reminders'), findsOneWidget);
      expect(
        find.textContaining("Notifications aren't sent in this version"),
        findsOneWidget,
      );
      expect(find.text('CHECKPOINT TARGETS'), findsOneWidget);
      final thresholds = state.milestoneThresholdsOz;
      final labels = state.milestoneTargetLabels;
      expect(labels.length, state.milestoneCount);
      for (var i = 0; i < labels.length; i++) {
        expect(find.text('${thresholds[i].round()} oz'), findsOneWidget);
        expect(find.text('by ${labels[i]}'), findsOneWidget);
      }
    });

    testWidgets('targets follow the milestone count', (tester) async {
      final state = await pumpScreen(tester);
      state.setMilestoneCount(2);
      await tester.pump();

      expect(find.textContaining('by '), findsNWidgets(2));
    });

    testWidgets('Spread across my day switch updates state and targets', (
      tester,
    ) async {
      final state = await pumpScreen(tester);
      expect(state.spreadMilestones, isTrue);
      final before = state.milestoneTargetLabels.toList();

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(state.spreadMilestones, isFalse);
      expect(state.milestoneTargetLabels, isNot(before));
      expect(find.text('by ${state.milestoneTargetLabels.first}'), findsOne);
    });

    testWidgets('Wake and Sleep tiles show times and open the picker', (
      tester,
    ) async {
      final state = await pumpScreen(tester);

      expect(find.text('WAKE'), findsOneWidget);
      expect(find.text('SLEEP'), findsOneWidget);
      expect(find.text(state.wakeTime), findsOneWidget);
      expect(find.text(state.sleepTime), findsOneWidget);

      await tester.tap(find.text('WAKE'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
    });

    testWidgets('no old reminder-schedule controls remain', (tester) async {
      await pumpScreen(tester);
      expect(find.text('SCHEDULED TIMES'), findsNothing);
      expect(find.text('Adaptive reminders'), findsNothing);
      expect(find.byIcon(Icons.add), findsNothing);
    });
  });
}
