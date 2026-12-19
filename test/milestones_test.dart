import 'package:flutter_test/flutter_test.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/utils/milestones.dart';

DrinkEntry _e(String id, double oz, DateTime t) => DrinkEntry(
  id: id,
  name: 'Water',
  icon: 'water_drop',
  oz: oz,
  hydration: oz,
  time: t,
  source: 'Test',
);

void main() {
  group('milestoneThresholds', () {
    test('splits evenly and ends exactly at the goal', () {
      expect(milestoneThresholds(128, 4), [32, 64, 96, 128]);
      expect(milestoneThresholds(128, 2), [64, 128]);
    });

    test('uses rounded steps and the last threshold is the goal', () {
      expect(milestoneThresholds(128, 3), [43, 86, 128]);
      expect(milestoneThresholds(100, 3), [33, 66, 100]);
      expect(milestoneThresholds(90.5, 2).last, 90.5);
    });
  });

  group('milestonesReached', () {
    test('counts thresholds at or below the total', () {
      final t = milestoneThresholds(128, 4);
      expect(milestonesReached(0, t), 0);
      expect(milestonesReached(31.9, t), 0);
      expect(milestonesReached(32, t), 1);
      expect(milestonesReached(70, t), 2);
      expect(milestonesReached(128, t), 4);
      expect(milestonesReached(500, t), 4);
    });

    test('tolerates floating point error just under a threshold', () {
      final t = milestoneThresholds(128, 4);
      expect(milestonesReached(31.999, t), 1);
    });
  });

  group('clock helpers', () {
    test('parseClockMinutes handles 12h strings', () {
      expect(parseClockMinutes('7:00 AM'), 420);
      expect(parseClockMinutes('10:30 PM'), 1350);
      expect(parseClockMinutes('12:00 AM'), 0);
      expect(parseClockMinutes('12:15 PM'), 735);
      expect(parseClockMinutes('garbage'), isNull);
      expect(parseClockMinutes('13:00 AM'), isNull);
    });

    test('formatClockMinutes wraps past midnight', () {
      expect(formatClockMinutes(600), '10:00 AM');
      expect(formatClockMinutes(780), '1:00 PM');
      expect(formatClockMinutes(0), '12:00 AM');
      expect(formatClockMinutes(720), '12:00 PM');
      expect(formatClockMinutes(1440 + 60), '1:00 AM');
    });

    test('formatClock formats a DateTime', () {
      expect(formatClock(DateTime(2026, 1, 1, 9, 52)), '9:52 AM');
    });
  });

  group('milestoneTargetMinutes', () {
    test('fixed defaults when spread is off', () {
      List<String> labels(int n) => milestoneTargetMinutes(
        count: n,
        spread: false,
        wake: '7:00 AM',
        sleep: '10:30 PM',
      ).map(formatClockMinutes).toList();
      expect(labels(4), ['10:00 AM', '1:00 PM', '4:00 PM', '7:00 PM']);
      expect(labels(3), ['11:00 AM', '3:00 PM', '7:00 PM']);
      expect(labels(2), ['1:00 PM', '7:00 PM']);
    });

    test('spread is even between wake and sleep, snapped to 15 minutes', () {
      final m = milestoneTargetMinutes(
        count: 4,
        spread: true,
        wake: '7:00 AM',
        sleep: '10:30 PM',
      );
      expect(m.map(formatClockMinutes).toList(), [
        '10:00 AM',
        '1:15 PM',
        '4:15 PM',
        '7:30 PM',
      ]);
      expect(m.every((x) => x % 15 == 0), isTrue);
    });

    test('spread supports a sleep time after midnight', () {
      final m = milestoneTargetMinutes(
        count: 2,
        spread: true,
        wake: '8:00 AM',
        sleep: '2:00 AM',
      );
      // Span is 18h: 8:00 + 6h and + 12h.
      expect(m, [840, 1200]);
    });

    test('unparseable wake/sleep fall back to defaults', () {
      final m = milestoneTargetMinutes(
        count: 2,
        spread: true,
        wake: 'x',
        sleep: 'y',
      );
      expect(m.length, 2);
      expect(m.first, greaterThan(420));
    });
  });

  group('milestoneHitTimes', () {
    test('returns the time each threshold was crossed, in order', () {
      final t = milestoneThresholds(128, 4);
      final day = DateTime(2026, 5, 5);
      final entries = [
        _e('b', 16, day.add(const Duration(hours: 11))),
        _e('a', 20, day.add(const Duration(hours: 9))),
        _e('c', 30, day.add(const Duration(hours: 14))),
      ];
      // 20 @9, 36 @11 (>=32), 66 @14 (>=64).
      expect(milestoneHitTimes(entries, t), [
        day.add(const Duration(hours: 11)),
        day.add(const Duration(hours: 14)),
      ]);
    });

    test('a single large log can cross several thresholds at once', () {
      final t = milestoneThresholds(128, 4);
      final at = DateTime(2026, 5, 5, 12);
      expect(milestoneHitTimes([_e('a', 70, at)], t), [at, at]);
    });

    test('empty when nothing logged', () {
      expect(milestoneHitTimes([], milestoneThresholds(128, 4)), isEmpty);
    });
  });
}
