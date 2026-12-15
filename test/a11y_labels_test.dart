import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/screens/home_screen.dart';
import 'package:wave/screens/onboarding_screen.dart';
import 'package:wave/screens/privacy_screen.dart';
import 'package:wave/screens/reminders_screen.dart';
import 'package:wave/screens/smart_log_screen.dart';
import 'package:wave/state/app_state.dart';

import 'mock_health.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: AppState(),
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  group('Screen reader labels on main screens', () {
    testWidgets('HomeScreen tappable elements have labels', (tester) async {
      await pumpScreen(tester, const HomeScreen());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('SmartLogScreen tappable elements have labels', (tester) async {
      await pumpScreen(tester, const SmartLogScreen());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('RemindersScreen tappable elements have labels', (
      tester,
    ) async {
      await pumpScreen(tester, const RemindersScreen());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('PrivacyScreen tappable elements have labels', (tester) async {
      await pumpScreen(tester, const PrivacyScreen());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('OnboardingScreen tappable elements have labels', (
      tester,
    ) async {
      await pumpScreen(tester, const OnboardingScreen());
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });
}
