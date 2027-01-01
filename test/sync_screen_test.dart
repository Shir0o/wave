import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/screens/sync_screen.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('SyncScreen Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'Renders SyncScreen, toggles connection, syncs, and edits permissions',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final state = AppState();

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(home: SyncScreen()),
          ),
        );

        // Verify page layout
        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Health Connect'), findsOneWidget);
        expect(
          find.textContaining('Each milestone saves as one water entry'),
          findsOneWidget,
        );
        expect(find.text('PERMISSIONS'), findsOneWidget);
        expect(find.text('OTHER APPS'), findsNothing);
        expect(find.text('Replay setup'), findsOneWidget);

        // Verify connection card status is Not connected initially (opt-in)
        expect(find.text('Not connected'), findsOneWidget);

        // Find connection switch
        final switches = find.byType(Switch);
        expect(
          switches,
          findsAtLeastNWidgets(6),
        ); // 1 for HC, 5 for permissions

        // Tap the first switch (Health Connect connection) to opt in
        await tester.tap(switches.first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, true);
        expect(find.text('Connected & syncing'), findsOneWidget);

        // Disconnect
        await tester.tap(switches.first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, false);
        expect(find.text('Not connected'), findsOneWidget);

        // Re-enable connection
        await tester.tap(switches.first);
        await tester.pump(const Duration(milliseconds: 100));
        expect(state.healthConnectConnected, true);

        // Tap "Sync now" button
        final syncNowBtn = find.text('Sync now');
        expect(syncNowBtn, findsOneWidget);
        await tester.tap(syncNowBtn);

        // syncNow triggers showToast with 1900ms timer
        await tester.pump(const Duration(seconds: 2));
        expect(state.lastSyncStr, 'just now');

        // Tap on a permission switch (read hydration - the first permission in the list, index 0, so switch at index 1)
        expect(tester.widget<Switch>(switches.at(1)).value, true);
        await tester.tap(switches.at(1));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.widget<Switch>(switches.at(1)).value, false);
        await tester.tap(switches.at(1));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.widget<Switch>(switches.at(1)).value, true);
        // Let the permission-granted and sync toasts clear their timers.
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(seconds: 2));

        // Tap "Replay setup"
        final replayBtn = find.text('Replay setup');
        expect(replayBtn, findsOneWidget);
        await tester.tap(replayBtn);
        await tester.pump();
        expect(state.currentScreen, 'onboard');
      },
    );

    testWidgets('does not show the removed Fitbit placeholder', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );

      expect(find.text('Fitbit'), findsNothing);
      expect(find.text('OTHER APPS'), findsNothing);
    });

    testWidgets('Export dialog warns and copies JSON with auto-clear', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var clipboard = '';
      var clipboardWrites = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboardWrites++;
            clipboard = (call.arguments as Map)['text'] as String;
          } else if (call.method == 'Clipboard.getData') {
            return {'text': clipboard};
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final state = AppState();
      state.entries.clear();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );

      final exportFinder = find.text('Export my data');
      await tester.ensureVisible(exportFinder);
      await tester.pump();
      await tester.tap(exportFinder);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('"app": "Wave"'), findsOneWidget);
      expect(find.textContaining('not encrypted'), findsOneWidget);
      expect(find.textContaining('60 seconds'), findsOneWidget);

      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      expect(clipboard, contains('"schemaVersion": 1'));
      expect(clipboardWrites, 1);
      expect(
        state.toastMessage,
        'Data copied; clipboard clears in 60s while Wave is open or when you '
        'return',
      );
      expect(find.byType(AlertDialog), findsNothing);

      // Still present before the auto-clear deadline.
      await tester.pump(const Duration(seconds: 59));
      expect(clipboard, contains('"schemaVersion": 1'));

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(clipboard, isEmpty);
      expect(clipboardWrites, 2);
    });

    testWidgets('Export auto-clear leaves changed clipboard content alone', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var clipboard = '';
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          } else if (call.method == 'Clipboard.getData') {
            return {'text': clipboard};
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );

      final exportFinder = find.text('Export my data');
      await tester.ensureVisible(exportFinder);
      await tester.pump();
      await tester.tap(exportFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(clipboard, contains('"app": "Wave"'));

      clipboard = 'something else the user copied';
      await tester.pump(const Duration(seconds: 61));
      await tester.pump();
      expect(clipboard, 'something else the user copied');
    });

    testWidgets('Export dialog frames JSON preview in a scrollable well', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );

      final exportFinder = find.text('Export my data');
      await tester.ensureVisible(exportFinder);
      await tester.pump();
      await tester.tap(exportFinder);
      await tester.pumpAndSettle();

      final previewFinder = find.byKey(const ValueKey('export-json-preview'));
      expect(previewFinder, findsOneWidget);
      expect(
        find.descendant(
          of: previewFinder,
          matching: find.textContaining('"app": "Wave"'),
        ),
        findsOneWidget,
      );

      final scrollbarFinder = find.descendant(
        of: previewFinder,
        matching: find.byType(Scrollbar),
      );
      expect(scrollbarFinder, findsOneWidget);
      expect(tester.widget<Scrollbar>(scrollbarFinder).thumbVisibility, isTrue);
    });

    for (final isDark in [false, true]) {
      testWidgets('Export dialog fits compact 320x568 at 1.6x '
          '(${isDark ? 'dark' : 'light'})', (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 568));
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;

        addTearDown(() async {
          await tester.binding.setSurfaceSize(null);
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        final state = AppState();
        if (isDark) {
          state.toggleTheme();
        }

        await tester.pumpWidget(
          ChangeNotifierProvider<AppState>.value(
            value: state,
            child: const MaterialApp(home: SyncScreen()),
          ),
        );

        final exportFinder = find.text('Export my data');
        await tester.ensureVisible(exportFinder);
        await tester.pump();
        await tester.tap(exportFinder);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.byKey(const ValueKey('export-json-preview')),
          findsOneWidget,
        );
        Object? exception;
        while ((exception = tester.takeException()) != null) {
          fail(
            'Layout/rendering exception at 320x568 @ 1.6x '
            '(${isDark ? 'dark' : 'light'}): $exception',
          );
        }
      });
    }

    testWidgets('Delete all data requires confirmation and clears logs', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      state.addDrinkEntry(
        DrinkEntry(
          id: 'keep-me',
          name: 'Water',
          icon: 'water_drop',
          oz: 8.0,
          hydration: 8.0,
          time: DateTime.now(),
          source: 'Quick add',
        ),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      final deleteFinder = find.text('Delete all data');
      await tester.ensureVisible(deleteFinder);
      await tester.pump();
      await tester.tap(deleteFinder);
      await tester.pumpAndSettle();
      expect(find.text('Delete all data?'), findsOneWidget);
      expect(
        find.textContaining(
          'already written to Health Connect or Apple Health',
        ),
        findsOneWidget,
      );

      // Cancel keeps entries intact.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(state.entries, isNotEmpty);

      await tester.tap(deleteFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete all'));
      await tester.pumpAndSettle();

      expect(state.entries, isEmpty);
      expect(state.toastMessage, 'All data deleted');
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Privacy Policy tile opens the policy screen and back pops', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: SyncScreen()),
        ),
      );

      final privacyFinder = find.text('Privacy Policy');
      await tester.ensureVisible(privacyFinder);
      await tester.pump();
      await tester.tap(privacyFinder);
      await tester.pumpAndSettle();

      expect(find.text('Notice at Collection'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('DATA & PRIVACY'), findsOneWidget);
    });
  });
}
