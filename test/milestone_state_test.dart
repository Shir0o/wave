import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wave/models/drink_entry.dart';
import 'package:wave/state/app_state.dart';
import 'package:wave/utils/milestones.dart';

import 'mock_health.dart';

Future<AppState> _state([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final s = AppState();
  await Future.delayed(const Duration(milliseconds: 100));
  return s;
}

DrinkEntry _entry(String id, double oz, DateTime t) => DrinkEntry(
  id: id,
  name: 'Water',
  icon: 'water_drop',
  oz: oz,
  hydration: oz,
  time: t,
  source: 'Test',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  mockPlatformChannels();

  group('milestone settings', () {
    test('defaults: 4 milestones, milestone mode, spread on', () async {
      final s = await _state();
      expect(s.milestoneCount, 4);
      expect(s.loggingMode, LoggingMode.milestones);
      expect(s.spreadMilestones, isTrue);
    });

    test('setters update, persist, and reload', () async {
      final s = await _state();
      s.setMilestoneCount(3);
      s.setLoggingMode(LoggingMode.everyDrink);
      s.setSpreadMilestones(false);
      await Future.delayed(const Duration(milliseconds: 50));
      expect(s.milestoneCount, 3);
      expect(s.loggingMode, LoggingMode.everyDrink);
      expect(s.spreadMilestones, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('milestoneCount'), 3);
      expect(prefs.getString('loggingMode'), 'everyDrink');
      expect(prefs.getBool('spreadMilestones'), false);

      final reloaded = await _state({
        'milestoneCount': 2,
        'loggingMode': 'everyDrink',
        'spreadMilestones': false,
      });
      expect(reloaded.milestoneCount, 2);
      expect(reloaded.loggingMode, LoggingMode.everyDrink);
      expect(reloaded.spreadMilestones, isFalse);
    });

    test('invalid counts are ignored; bad stored values fall back', () async {
      final s = await _state({'milestoneCount': 9, 'loggingMode': 'nonsense'});
      expect(s.milestoneCount, 4);
      expect(s.loggingMode, LoggingMode.milestones);
      s.setMilestoneCount(5);
      s.setMilestoneCount(1);
      expect(s.milestoneCount, 4);
    });

    test(
      'export includes milestone settings; delete-all resets them',
      () async {
        final s = await _state();
        s.setMilestoneCount(2);
        s.setLoggingMode(LoggingMode.everyDrink);
        s.setSpreadMilestones(false);
        final settings = s.exportData()['settings'] as Map<String, dynamic>;
        expect(settings['milestoneCount'], 2);
        expect(settings['loggingMode'], 'everyDrink');
        expect(settings['spreadMilestones'], false);

        await s.deleteAllData();
        expect(s.milestoneCount, 4);
        expect(s.loggingMode, LoggingMode.milestones);
        expect(s.spreadMilestones, isTrue);
      },
    );
  });

  group('milestone derived state', () {
    test('size, thresholds and next index follow goal and count', () async {
      final s = await _state({'goalOz': 128.0});
      expect(s.milestoneSizeOz, 32);
      expect(s.milestoneThresholdsOz, [32, 64, 96, 128]);
      expect(s.milestonesDone, 0);
      expect(s.nextMilestoneIndex, 0);
      expect(s.ozIntoNextMilestone, 0);
      expect(s.milestonesComplete, isFalse);

      s.setMilestoneCount(3);
      expect(s.milestoneSizeOz, 43);
      expect(s.milestoneThresholdsOz, [43, 86, 128]);
    });

    test('an uneven goal still adds up to the goal', () async {
      final s = await _state({'goalOz': 100.0, 'milestoneCount': 3});
      for (final size in [33, 33, 34]) {
        expect(s.milestoneSizeOz, size);
        s.logMilestone();
      }
      expect(s.entries.map((e) => e.oz), [33, 33, 34]);
      expect(s.totalConsumedToday, 100);
      expect(s.milestonesComplete, isTrue);
      expect(s.milestoneSizeOz, 34);
    });

    test('exact logs count toward milestones', () async {
      final s = await _state({'goalOz': 128.0});
      final now = DateTime.now();
      s.addDrinkEntry(_entry('a', 40, now));
      expect(s.milestonesDone, 1);
      expect(s.nextMilestoneIndex, 1);
      expect(s.ozIntoNextMilestone, 8);
      s.addDrinkEntry(_entry('b', 100, now));
      expect(s.milestonesDone, 4);
      expect(s.milestonesComplete, isTrue);
      expect(s.nextMilestoneIndex, 4);
    });

    test('entries from other days do not count today', () async {
      final s = await _state({'goalOz': 128.0});
      s.addDrinkEntry(
        _entry('y', 128, DateTime.now().subtract(const Duration(days: 1))),
      );
      expect(s.milestonesDone, 0);
    });

    test('target labels honour spread setting', () async {
      final s = await _state();
      expect(s.milestoneTargetLabels, [
        '10:00 AM',
        '1:15 PM',
        '4:15 PM',
        '7:30 PM',
      ]);
      s.setSpreadMilestones(false);
      expect(s.milestoneTargetLabels, [
        '10:00 AM',
        '1:00 PM',
        '4:00 PM',
        '7:00 PM',
      ]);
      expect(s.milestoneTargetMinutes, [600, 780, 960, 1140]);
      s.setSpreadMilestones(true);
      s.setWakeTime('8:00 AM');
      s.setSleepTime('11:00 PM');
      expect(s.milestoneTargetMinutes.first, 11 * 60);
    });

    test('isBehindNextTarget compares the clock to the next target', () async {
      final s = await _state({'goalOz': 128.0});
      s.setSpreadMilestones(false);
      final day = DateTime(2026, 6, 1);
      expect(
        s.isBehindNextTarget(now: day.add(const Duration(hours: 9))),
        false,
      );
      expect(
        s.isBehindNextTarget(
          now: day.add(const Duration(hours: 10, minutes: 1)),
        ),
        true,
      );
    });

    test('isBehindNextTarget is false when complete', () async {
      final s = await _state({'goalOz': 128.0});
      s.addDrinkEntry(_entry('a', 128, DateTime.now()));
      expect(
        s.isBehindNextTarget(now: DateTime.now().add(const Duration(days: 0))),
        false,
      );
    });

    test('hit times list when each milestone was reached today', () async {
      final s = await _state({'goalOz': 128.0});
      final d = DateTime.now();
      final t1 = DateTime(d.year, d.month, d.day, 0, 1);
      final t2 = DateTime(d.year, d.month, d.day, 0, 2);
      s.addDrinkEntry(_entry('a', 20, t1));
      s.addDrinkEntry(_entry('b', 20, t2));
      expect(s.milestoneHitTimesToday, [t2]);
    });
  });

  group('logMilestone / undoLastMilestone', () {
    test('logs one milestone-sized entry marked as a milestone', () async {
      final s = await _state({'goalOz': 128.0});
      final now = DateTime.now();
      s.logMilestone(now: now);
      expect(s.entries.length, 1);
      final e = s.entries.single;
      expect(e.oz, 32);
      expect(e.hydration, 32);
      expect(e.source, milestoneSource);
      expect(e.time, now);
      expect(s.milestonesDone, 1);
      expect(s.totalConsumedToday, 32);
    });

    test('last milestone ends exactly at the goal', () async {
      final s = await _state({'goalOz': 100.0});
      s.setMilestoneCount(3);
      for (var i = 0; i < 3; i++) {
        s.logMilestone();
      }
      expect(s.entries.map((e) => e.oz).toList(), [33, 33, 34]);
      expect(s.totalConsumedToday, 100);
      expect(s.milestonesComplete, isTrue);
    });

    test('is a no-op once every milestone is reached', () async {
      final s = await _state({'goalOz': 128.0});
      for (var i = 0; i < 6; i++) {
        s.logMilestone();
      }
      expect(s.entries.length, 4);
      expect(s.totalConsumedToday, 128);
    });

    test('persists entries (encrypted) and survives reload', () async {
      final s = await _state({'goalOz': 128.0});
      s.logMilestone();
      await Future.delayed(const Duration(milliseconds: 50));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('entriesEncrypted'), isNotNull);
      final reloaded = await _state(
        Map<String, Object>.fromEntries(
          prefs.getKeys().map((k) => MapEntry(k, prefs.get(k)!)),
        ),
      );
      expect(reloaded.entries.single.source, milestoneSource);
    });

    test('undo removes only the latest milestone entry from today', () async {
      final s = await _state({'goalOz': 128.0});
      final now = DateTime.now();
      s.logMilestone(now: now);
      s.addDrinkEntry(_entry('exact', 5, now));
      s.logMilestone(now: now.add(const Duration(seconds: 1)));
      expect(s.entries.length, 3);

      s.undoLastMilestone();
      expect(s.entries.length, 2);
      expect(s.entries.where((e) => e.source == milestoneSource).length, 1);
      expect(s.entries.any((e) => e.id == 'exact'), isTrue);

      s.undoLastMilestone();
      s.undoLastMilestone(); // nothing left: no-op
      expect(s.entries.single.id, 'exact');
    });

    test('undo ignores milestone entries from earlier days', () async {
      final s = await _state({'goalOz': 128.0});
      s.logMilestone(now: DateTime.now().subtract(const Duration(days: 1)));
      s.undoLastMilestone();
      expect(s.entries.length, 1);
    });

    test('writes one WATER entry to Health Connect when connected', () async {
      final writes = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('flutter_health'), (
            call,
          ) async {
            if (call.method == 'writeData') writes.add(call);
            return call.method == 'getHealthConnectSdkStatus'
                ? 3
                : call.method == 'getData'
                ? []
                : call.method == 'getTotalStepsInInterval'
                ? 0
                : true;
          });
      addTearDown(mockPlatformChannels);

      final s = await _state({'goalOz': 128.0, 'healthConnectConnected': true});
      s.togglePermission(1); // opt in to Write hydration
      await Future.delayed(const Duration(milliseconds: 50));
      writes.clear();
      s.logMilestone();
      await Future.delayed(const Duration(milliseconds: 50));
      expect(writes.length, 1);
      expect(jsonEncode(writes.single.arguments), contains('WATER'));
    });
  });

  group('synced steps and weight leave the goal alone', () {
    tearDown(mockPlatformChannels);

    test('steps arriving mid-day keep four 32 oz checkpoints', () async {
      mockHealthReadings(steps: 1050);
      final s = await _state(connectedPrefs(activity: true));
      await s.syncNow(silent: true);
      expect(s.activityExtraLabel(), '+4 oz for 1,000 steps today');
      expect(s.goalOz, 128);

      s.logMilestone();
      expect(s.entries.single.oz, 32);
      expect(s.milestonesDone, 1);

      mockHealthReadings(steps: 9400);
      await s.syncNow(silent: true);
      expect(s.activityExtraLabel(), '+36 oz for 9,000 steps today');
      expect(s.goalOz, 128);
      expect(s.milestoneSizeOz, 32);
      expect(s.milestoneThresholdsOz, [32, 64, 96, 128]);
      expect(s.milestonesDone, 1);

      for (var i = 0; i < 3; i++) {
        s.logMilestone();
      }
      expect(s.entries.map((e) => e.oz), [32, 32, 32, 32]);
      expect(s.totalConsumedToday, 128);
      expect(s.milestonesComplete, isTrue);
      expect(s.currentStreak, 1);
      expect(s.weeklyMilestonesHit().last, 4);
    });

    test('the extra shows only for today, when on and connected', () async {
      mockHealthReadings(steps: 5200);
      final s = await _state(connectedPrefs(activity: true));
      await s.syncNow(silent: true);
      expect(s.activityExtraLabel(), '+20 oz for 5,000 steps today');
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(s.activityExtraLabel(now: tomorrow), isNull);

      mockHealthReadings(steps: 999);
      await s.syncNow(silent: true);
      expect(s.activityExtraLabel(), isNull);

      mockHealthReadings(steps: 5200);
      await s.syncNow(silent: true);
      s.togglePermission(3);
      expect(s.activityExtraLabel(), isNull);
    });

    test('weight suggests a goal and never replaces it', () async {
      mockHealthReadings(weightKg: 72.6); // about 160 lb
      final s = await _state(connectedPrefs(weight: true));
      await s.syncNow(silent: true);
      expect(s.weightGoalOz, 80);
      expect(s.goalOz, 128);
      expect(s.milestoneSizeOz, 32);

      s.togglePermission(4);
      expect(s.weightGoalOz, isNull);
    });

    test('saved switches keep their state but get the new wording', () async {
      final s = await _state(connectedPrefs(activity: true));
      expect(s.permissions[3]['enabled'], isTrue);
      expect(s.permissions[3]['desc'], contains('4 oz per 1,000 steps'));
      expect(s.permissions[4]['enabled'], isFalse);
      expect(s.permissions[4]['desc'], contains('for you to accept'));
    });
  });

  group('trends support', () {
    test('old entries without a milestone flag still parse', () {
      final e = DrinkEntry.fromJson({
        'id': '1',
        'name': 'Water',
        'icon': 'water_drop',
        'oz': 8,
        'hydration': 8,
        'time': '2026-07-06T10:00:00Z',
        'source': 'Quick add',
      });
      expect(e.source, 'Quick add');
    });

    test('weeklyMilestonesHit gives hits for the last 7 days', () async {
      final s = await _state({'goalOz': 128.0});
      final now = DateTime(2026, 6, 10, 20);
      DateTime day(int back) => now.subtract(Duration(days: back));
      s.entries
        ..add(_entry('t', 64, day(0)))
        ..add(_entry('y', 128, day(1)))
        ..add(_entry('o', 40, day(6)))
        ..add(_entry('x', 128, day(7))); // outside window
      expect(s.weeklyMilestonesHit(now: now), [1, 0, 0, 0, 0, 4, 2]);
    });

    test('currentStreak means every milestone hit (goal reached)', () async {
      final s = await _state({'goalOz': 128.0});
      final now = DateTime.now();
      for (var i = 0; i < 3; i++) {
        s.entries.add(_entry('d$i', 128, now.subtract(Duration(days: i))));
      }
      s.entries.add(_entry('miss', 96, now.subtract(const Duration(days: 3))));
      expect(s.currentStreak, 3);
      expect(s.weeklyMilestonesHit().sublist(4), [4, 4, 4]);
    });

    test(
      'usualMilestoneMinutes averages hit time per milestone index',
      () async {
        final s = await _state({'goalOz': 128.0});
        final now = DateTime(2026, 6, 10, 20);
        DateTime at(int back, int h, int m) =>
            DateTime(now.year, now.month, now.day - back, h, m);
        // Day 0: milestone 1 at 9:00, milestone 2 at 13:00.
        s.entries
          ..add(_entry('a', 32, at(0, 9, 0)))
          ..add(_entry('b', 32, at(0, 13, 0)))
          // Day 1: milestone 1 at 10:00 only.
          ..add(_entry('c', 32, at(1, 10, 0)));
        final usual = s.usualMilestoneMinutes(now: now);
        expect(usual.length, 4);
        expect(usual[0], 9 * 60 + 30);
        expect(usual[1], 13 * 60);
        expect(usual[2], isNull);
        expect(usual[3], isNull);
      },
    );
  });
}
