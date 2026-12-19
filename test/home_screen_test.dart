import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/screens/home_screen.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/widgets/wave_painter.dart';
import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  testWidgets('Hero wave fills the screen width instead of collapsing to 0', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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
    SharedPreferences.setMockInitialValues({'hasCompletedOnboarding': true});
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
    SharedPreferences.setMockInitialValues({'hasCompletedOnboarding': true});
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
}
