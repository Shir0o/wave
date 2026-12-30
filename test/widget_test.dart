import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/main.dart';
import 'package:wave/state/app_state.dart';
import 'mock_health.dart';

class NoTransitionsBuilder extends PageTransitionsBuilder {
  const NoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('WaveApp Integration Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        'hasCompletedOnboarding': true,
        'loggingMode': 'everyDrink',
      });
    });

    testWidgets('WaveApp full flow integration test', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: ThemeData(
              pageTransitionsTheme: PageTransitionsTheme(
                builders: {
                  for (var platform in TargetPlatform.values)
                    platform: const NoTransitionsBuilder(),
                },
              ),
            ),
            home: const MainNavigationWrapper(),
          ),
        ),
      );

      // Settle initial loading frames
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Verify Home Screen elements are found
      expect(find.text("Today's drinks"), findsOneWidget);
      expect(find.text('Glass'), findsOneWidget);
      expect(find.text('Bottle'), findsOneWidget);
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('OZ'), findsNothing);

      // 2. Toggle theme directly to verify state and UI updates
      state.toggleTheme();
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.isDarkTheme, true);

      // Toggle back to light theme
      state.toggleTheme();
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.isDarkTheme, false);

      // 3. Perform Quick Add and check toast notification
      final glassFinder = find.text('Glass');
      await tester.tap(glassFinder);
      await tester.pump(const Duration(milliseconds: 200));

      // Toast message should show +8 oz Water
      expect(state.toastMessage, '+8 oz Water');
      expect(find.text('+8 oz Water'), findsOneWidget);

      // 4. Navigate using bottom navigation (e.g. to Reminders screen)
      final remindersTabFinder = find.text('Reminders');
      expect(remindersTabFinder, findsOneWidget);
      await tester.tap(remindersTabFinder);
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.currentScreen, 'reminders');
      expect(find.text('CHECKPOINT TARGETS'), findsOneWidget);

      // 5. Navigate to Trends screen
      final trendsTabFinder = find.text('Trends');
      expect(trendsTabFinder, findsOneWidget);
      await tester.tap(trendsTabFinder);
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.currentScreen, 'stats');
      expect(find.text('STREAK'), findsOneWidget);

      // 6. Navigate to Settings screen
      final settingsTabFinder = find.text('Settings');
      expect(settingsTabFinder, findsOneWidget);
      expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
      await tester.tap(settingsTabFinder);
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.currentScreen, 'sync');
      expect(find.text('Health Connect'), findsWidgets);

      // 7. Four even tabs share the bar, with no button between them
      expect(find.byType(FloatingActionButton), findsNothing);
      final tabs = find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byType(InkWell),
      );
      expect(tabs, findsNWidgets(4));
      for (var i = 1; i < 4; i++) {
        expect(
          tester.getRect(tabs.at(i)).left,
          moreOrLessEquals(tester.getRect(tabs.at(i - 1)).right),
        );
      }

      // 8. Go back to Home
      await tester.tap(find.text('Today'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(state.currentScreen, 'home');
      expect(find.text('Smart log'), findsNothing);

      // 9. Remove a drink item by dismissing it
      final initialLength = state.entries.length;
      final dismissibleFinder = find.byType(Dismissible).first;
      expect(dismissibleFinder, findsOneWidget);

      // Swipe left on dismissible
      await tester.drag(dismissibleFinder, const Offset(-500.0, 0.0));

      // Pump multiple frames of 100ms to let the dismiss animation and the toast timer fully resolve.
      // Total elapsed duration = 40 * 100ms = 4.0 seconds, which easily covers the 300ms swipe/resize + 1.9s toast.
      for (int i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(state.entries.length, initialLength - 1);
    });

    testWidgets(
      'WaveApp handles onboard screen correctly in main navigation shell',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = AppState();
        state.navigateTo('onboard');

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: MaterialApp(
              theme: ThemeData(
                pageTransitionsTheme: PageTransitionsTheme(
                  builders: {
                    for (var platform in TargetPlatform.values)
                      platform: const NoTransitionsBuilder(),
                  },
                ),
              ),
              home: const MainNavigationWrapper(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(state.currentScreen, 'onboard');
        expect(
          find.text('Privacy Policy & Notice at Collection'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Fresh install opens onboarding with Notice at Collection', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: ThemeData(
              pageTransitionsTheme: PageTransitionsTheme(
                builders: {
                  for (var platform in TargetPlatform.values)
                    platform: const NoTransitionsBuilder(),
                },
              ),
            ),
            home: const MainNavigationWrapper(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(state.currentScreen, 'onboard');
      expect(
        find.text('Privacy Policy & Notice at Collection'),
        findsOneWidget,
      );
    });
  });
}
