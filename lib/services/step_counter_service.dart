import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// 12345 -> "12,345"
String formatSteps(int n) => n
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

class DayRecord {
  int steps;
  int goal; // goal that applied on that day (so changing the goal never rewrites history)

  DayRecord(this.steps, this.goal);

  bool get met => steps >= goal;

  Map<String, dynamic> toJson() => {'s': steps, 'g': goal};

  factory DayRecord.fromJson(Map<String, dynamic> j) =>
      DayRecord((j['s'] as num).toInt(), (j['g'] as num).toInt());
}

class StepSnapshot {
  final int steps;
  final int goal;
  final int streak;
  final Set<String> metDays; // date keys (yyyy-MM-dd) where the goal was met

  const StepSnapshot({
    required this.steps,
    required this.goal,
    required this.streak,
    required this.metDays,
  });

  const StepSnapshot.empty()
      : steps = 0,
        goal = StepTracker.defaultGoal,
        streak = 0,
        metDays = const {};

  bool get goalHitToday => steps >= goal;
}

/// Single source of truth for steps, goal and streak.
/// Safe to call from the UI isolate AND from the background worker isolate.
class StepTracker {
  static const int defaultGoal = 10000;
  static const int minGoal = 1000;
  static const int maxGoal = 30000;

  static const _lastRawKey = 'tracker_last_raw';
  static const _historyKey = 'tracker_history';
  static const _goalKey = 'tracker_goal';

  static String keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // reload() is essential: the worker isolate and the UI isolate each cache
  // SharedPreferences, so without it they would overwrite each other's data.
  static Future<SharedPreferences> _prefs() async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p;
  }

  static Map<String, DayRecord> _load(SharedPreferences p) {
    final raw = p.getString(_historyKey);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map(
            (k, v) => MapEntry(k, DayRecord.fromJson(v as Map<String, dynamic>)),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _save(
      SharedPreferences p,
      Map<String, DayRecord> history,
      ) async {
    // keep roughly the last 400 days
    if (history.length > 400) {
      final keys = history.keys.toList()..sort();
      for (final k in keys.take(history.length - 400)) {
        history.remove(k);
      }
    }
    await p.setString(
      _historyKey,
      jsonEncode(history.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  /// Feed every raw pedometer reading in here (steps since device boot).
  /// Returns today's step count.
  static Future<int> record(int rawSteps) async {
    final prefs = await _prefs();
    final history = _load(prefs);
    final goal = prefs.getInt(_goalKey) ?? defaultGoal;
    final todayKey = keyOf(DateTime.now());
    final lastRaw = prefs.getInt(_lastRawKey);

    int delta = 0;
    if (lastRaw != null) {
      // raw < lastRaw means the phone rebooted: the counter restarted at 0,
      // so everything it shows now is new.
      delta = rawSteps >= lastRaw ? rawSteps - lastRaw : rawSteps;
    }

    final rec = history[todayKey] ?? DayRecord(0, goal);
    rec.steps += delta;
    history[todayKey] = rec;

    await prefs.setInt(_lastRawKey, rawSteps);
    await _save(prefs, history);
    return rec.steps;
  }

  static Future<int> getGoal() async =>
      (await _prefs()).getInt(_goalKey) ?? defaultGoal;

  /// New goal applies from today onward; past days keep the goal they had.
  static Future<void> setGoal(int goal) async {
    final g = goal.clamp(minGoal, maxGoal).toInt();
    final prefs = await _prefs();
    await prefs.setInt(_goalKey, g);

    final history = _load(prefs);
    final k = keyOf(DateTime.now());
    final rec = history[k] ?? DayRecord(0, g);
    rec.goal = g;
    history[k] = rec;
    await _save(prefs, history);
  }

  static Future<StepSnapshot> snapshot() async {
    final prefs = await _prefs();
    final history = _load(prefs);
    final goal = prefs.getInt(_goalKey) ?? defaultGoal;
    final now = DateTime.now();

    return StepSnapshot(
      steps: history[keyOf(now)]?.steps ?? 0,
      goal: goal,
      streak: _streak(history, now),
      metDays: {
        for (final e in history.entries)
          if (e.value.met) e.key,
      },
    );
  }

  /// Consecutive days with goal met, ending today (if met) or yesterday.
  static int _streak(Map<String, DayRecord> history, DateTime now) {
    var day = DateTime(now.year, now.month, now.day);
    if (!(history[keyOf(day)]?.met ?? false)) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    var streak = 0;
    while (history[keyOf(day)]?.met ?? false) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }
}

// ---------------------------------------------------------------------------
// Background sampling: wakes the app roughly every 15 min (Android minimum),
// reads the hardware step counter once and stores it. The sensor itself keeps
// counting while the app is closed; this just makes sure the steps are put on
// the right day.
// ---------------------------------------------------------------------------

const _taskName = 'stepSampler';

@pragma('vm:entry-point')
void stepCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      final event = await Pedometer.stepCountStream.first.timeout(
        const Duration(seconds: 15),
      );
      await StepTracker.record(event.steps);
    } catch (e) {
      debugPrint('Background step sample failed: $e');
    }
    return true;
  });
}

Future<void> initBackgroundStepSampling() async {
  await Workmanager().initialize(stepCallbackDispatcher);
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(minutes: 15),
  );
}