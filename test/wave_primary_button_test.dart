import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave/widgets/wave_primary_button.dart';

void main() {
  testWidgets('renders gradient pill and invokes callback on tap', (
    WidgetTester tester,
  ) async {
    var taps = 0;
    final inkFinder = find.ancestor(
      of: find.text('Continue'),
      matching: find.byType(Ink),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: WavePrimaryButton(
                label: 'Continue',
                onPressed: () => taps++,
                gradientColors: const [Color(0xFF1F8FD0), Color(0xFF3BB4E8)],
                borderRadius: BorderRadius.circular(20),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 12,
                ),
                fontSize: 15,
                shadow: BoxShadow(
                  color: const Color(0xFF1F8FD0).withOpacity(0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(inkFinder, findsOneWidget);
    expect(tester.getSize(inkFinder).height, greaterThanOrEqualTo(48));

    final ink = tester.widget<Ink>(inkFinder);
    final decoration = ink.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors, const [Color(0xFF1F8FD0), Color(0xFF3BB4E8)]);
    expect(decoration.borderRadius, BorderRadius.circular(20));
    expect(decoration.boxShadow, isNull);

    final decoratedBoxes = tester.widgetList<DecoratedBox>(
      find.ancestor(
        of: find.byType(ElevatedButton),
        matching: find.byType(DecoratedBox),
      ),
    );
    final outerDecoration = decoratedBoxes
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .singleWhere((decoration) => decoration.boxShadow != null);
    expect(outerDecoration.borderRadius, BorderRadius.circular(20));
    expect(outerDecoration.boxShadow, hasLength(1));
    expect(outerDecoration.boxShadow!.single.offset, const Offset(0, 8));

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.clipBehavior, Clip.antiAlias);

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(taps, 1);
  });
}
