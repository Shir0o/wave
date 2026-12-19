import 'package:wave/models/drink_entry.dart';

/// Source label stamped on entries created by one-tap milestone logging.
const String milestoneSource = 'Milestone';

/// Whether the Today screen logs checkpoints or each individual drink.
enum LoggingMode { milestones, everyDrink }

const int _defaultWakeMinutes = 7 * 60;
const int _defaultSleepMinutes = 22 * 60 + 30;
const double _epsilon = 0.01;

/// Fixed target times (minutes after midnight) used when spreading is off.
const Map<int, List<int>> _fixedTargets = {
  2: [13 * 60, 19 * 60],
  3: [11 * 60, 15 * 60, 19 * 60],
  4: [10 * 60, 13 * 60, 16 * 60, 19 * 60],
};

/// Cumulative ounce thresholds for [count] milestones. Each step is
/// `goal / count` rounded to a whole ounce; the last threshold is exactly
/// [goal] so completing every milestone always equals reaching the goal.
List<double> milestoneThresholds(double goal, int count) {
  final step = (goal / count).roundToDouble();
  return [
    for (var i = 0; i < count; i++) i == count - 1 ? goal : step * (i + 1),
  ];
}

/// How many [thresholds] a [total] has reached (tolerant of float error).
int milestonesReached(double total, List<double> thresholds) =>
    thresholds.where((t) => total >= t - _epsilon).length;

/// Parses '7:00 AM' / '10:30 PM' into minutes after midnight, or null.
int? parseClockMinutes(String text) {
  final m = RegExp(
    r'^\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])\s*$',
  ).firstMatch(text);
  if (m == null) return null;
  final hour = int.parse(m.group(1)!);
  final minute = int.parse(m.group(2)!);
  if (hour < 1 || hour > 12 || minute > 59) return null;
  final pm = m.group(3)!.toLowerCase() == 'pm';
  return (hour % 12 + (pm ? 12 : 0)) * 60 + minute;
}

/// Formats minutes after midnight ('10:00 AM'); wraps past 24h.
String formatClockMinutes(int minutes) {
  final m = minutes % 1440;
  final hour = m ~/ 60;
  final minute = m % 60;
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  return '$h12:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
}

String formatClock(DateTime t) => formatClockMinutes(t.hour * 60 + t.minute);

/// Target time per milestone, in minutes after midnight (may exceed 1440 when
/// the sleep time falls after midnight). With [spread], targets are evenly
/// spaced between [wake] and [sleep] and snapped to 15 minutes; otherwise the
/// fixed defaults for [count] are used.
List<int> milestoneTargetMinutes({
  required int count,
  required bool spread,
  required String wake,
  required String sleep,
}) {
  if (!spread) return List<int>.of(_fixedTargets[count] ?? _fixedTargets[4]!);
  final wakeMin = parseClockMinutes(wake) ?? _defaultWakeMinutes;
  var sleepMin = parseClockMinutes(sleep) ?? _defaultSleepMinutes;
  if (sleepMin <= wakeMin) sleepMin += 1440;
  final span = sleepMin - wakeMin;
  return [
    for (var i = 0; i < count; i++)
      (((wakeMin + span * (i + 1) / (count + 1)) / 15).round()) * 15,
  ];
}

/// For one day's [entries], the time each reached threshold was crossed
/// (cumulative, in time order). Length == milestones reached that day.
List<DateTime> milestoneHitTimes(
  Iterable<DrinkEntry> entries,
  List<double> thresholds,
) {
  final sorted = entries.toList()..sort((a, b) => a.time.compareTo(b.time));
  final hits = <DateTime>[];
  var sum = 0.0;
  for (final e in sorted) {
    sum += e.hydration;
    while (hits.length < thresholds.length &&
        sum >= thresholds[hits.length] - _epsilon) {
      hits.add(e.time);
    }
  }
  return hits;
}
