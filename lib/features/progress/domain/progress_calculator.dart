import 'dart:math' as math;

import '../../../core/utils/date_utils.dart';
import 'entities/progress_summary.dart';
import 'entities/weight_entry.dart';
import 'entities/workout_log.dart';

/// Pure functions that turn raw logs into chart-ready numbers.
/// Kept free of Flutter/Firebase so it is easy to unit test.
class ProgressCalculator {
  const ProgressCalculator._();

  static ProgressSummary summarize({
    required List<WorkoutLog> workouts,
    required List<WeightEntry> weights,
    required int weeklyGoal,
    DateTime? now,
  }) {
    final today = AppDateUtils.dayOnly(now ?? DateTime.now());
    final sortedWorkouts = [...workouts]..sort((a, b) => b.date.compareTo(a.date));
    final sortedWeights = [...weights]..sort((a, b) => a.date.compareTo(b.date));

    // Group logs by calendar day.
    final byDay = <DateTime, List<WorkoutLog>>{};
    for (final w in sortedWorkouts) {
      byDay.putIfAbsent(AppDateUtils.dayOnly(w.date), () => []).add(w);
    }

    // Active days this week (Mon..Sun).
    final weekStart = AppDateUtils.startOfWeek(today);
    final activeDaysThisWeek = byDay.keys
        .where((d) => !d.isBefore(weekStart) && !d.isAfter(today))
        .length;

    // Streak: consecutive active days ending today (or yesterday, so the
    // streak doesn't look "broken" before today's workout).
    var streak = 0;
    var cursor = today;
    if (!byDay.containsKey(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (byDay.containsKey(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    List<DateTime> lastDays(int n) => List.generate(
          n,
          (i) => today.subtract(Duration(days: n - 1 - i)),
        );

    final days7 = lastDays(7);
    final days30 = lastDays(30);

    double volumeOn(DateTime d) =>
        (byDay[d] ?? const []).fold(0.0, (s, w) => s + w.volume);

    final last7Volume = days7.map(volumeOn).toList();
    final last7Exercises =
        days7.map((d) => (byDay[d]?.length ?? 0).toDouble()).toList();
    final last7Labels =
        days7.map((d) => AppDateUtils.weekdayShort[d.weekday - 1]).toList();

    final last30Volume = days30.map(volumeOn).toList();
    final last30Labels = days30.map(AppDateUtils.shortDate).toList();

    final split = <String, int>{};
    final cutoff = today.subtract(const Duration(days: 29));
    for (final w in sortedWorkouts) {
      if (AppDateUtils.dayOnly(w.date).isBefore(cutoff)) continue;
      split[w.muscleGroup] = (split[w.muscleGroup] ?? 0) + 1;
    }
    final sortedSplit = Map.fromEntries(
      split.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );

    final activity =
        lastDays(84).map((d) => byDay[d]?.length ?? 0).toList();

    // Personal records: heaviest weight per exercise.
    final best = <String, WorkoutLog>{};
    for (final w in sortedWorkouts) {
      if (w.weight <= 0) continue;
      final current = best[w.exerciseName];
      if (current == null ||
          w.weight > current.weight ||
          (w.weight == current.weight && w.reps > current.reps)) {
        best[w.exerciseName] = w;
      }
    }
    final records = best.values
        .map(
          (w) => PersonalRecord(
            exerciseName: w.exerciseName,
            weight: w.weight,
            reps: w.reps,
            date: w.date,
          ),
        )
        .toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));

    return ProgressSummary(
      workouts: sortedWorkouts,
      weights: sortedWeights,
      weeklyGoal: math.max(1, weeklyGoal),
      activeDaysThisWeek: activeDaysThisWeek,
      streak: streak,
      totalWorkouts: sortedWorkouts.length,
      totalVolume: sortedWorkouts.fold(0.0, (s, w) => s + w.volume),
      totalSets: sortedWorkouts.fold(0, (s, w) => s + w.sets),
      last7Labels: last7Labels,
      last7Volume: last7Volume,
      last7Exercises: last7Exercises,
      last30Labels: last30Labels,
      last30Volume: last30Volume,
      muscleSplit: sortedSplit,
      activity: activity,
      records: records.take(5).toList(),
    );
  }
}
