import 'package:equatable/equatable.dart';

import 'weight_entry.dart';
import 'workout_log.dart';

class PersonalRecord extends Equatable {
  const PersonalRecord({
    required this.exerciseName,
    required this.weight,
    required this.reps,
    required this.date,
  });

  final String exerciseName;
  final double weight;
  final int reps;
  final DateTime date;

  @override
  List<Object?> get props => [exerciseName, weight, reps, date];
}

/// Everything the dashboard and progress screens need, pre-computed.
class ProgressSummary extends Equatable {
  const ProgressSummary({
    required this.workouts,
    required this.weights,
    required this.weeklyGoal,
    required this.activeDaysThisWeek,
    required this.streak,
    required this.totalWorkouts,
    required this.totalVolume,
    required this.totalSets,
    required this.last7Labels,
    required this.last7Volume,
    required this.last7Exercises,
    required this.last30Labels,
    required this.last30Volume,
    required this.muscleSplit,
    required this.activity,
    required this.records,
  });

  final List<WorkoutLog> workouts;
  final List<WeightEntry> weights;
  final int weeklyGoal;
  final int activeDaysThisWeek;
  final int streak;
  final int totalWorkouts;
  final double totalVolume;
  final int totalSets;

  final List<String> last7Labels;
  final List<double> last7Volume;
  final List<double> last7Exercises;
  final List<String> last30Labels;
  final List<double> last30Volume;

  /// Muscle group -> number of logged exercises in the last 30 days.
  final Map<String, int> muscleSplit;

  /// Number of logged exercises per day for the last 12 weeks (84 days),
  /// oldest first, last item is today.
  final List<int> activity;
  final List<PersonalRecord> records;

  double get weeklyGoalProgress =>
      weeklyGoal <= 0 ? 0 : activeDaysThisWeek / weeklyGoal;

  bool get hasWorkouts => workouts.isNotEmpty;

  WeightEntry? get latestWeight => weights.isEmpty ? null : weights.last;

  /// Weight change between the first and last entry (negative = lost).
  double? get weightChange =>
      weights.length < 2 ? null : weights.last.weight - weights.first.weight;

  List<WorkoutLog> get recent => workouts.take(15).toList();

  @override
  List<Object?> get props => [workouts, weights, weeklyGoal];
}
