import 'package:flutter_test/flutter_test.dart';

import 'package:gym/core/constants/muscle_groups.dart';
import 'package:gym/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:gym/features/progress/domain/entities/weight_entry.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/domain/progress_calculator.dart';

WorkoutLog _log(
  String id,
  DateTime date, {
  String group = 'Chest',
  String name = 'Bench Press',
  double weight = 50,
  int sets = 3,
  int reps = 10,
}) =>
    WorkoutLog(
      id: id,
      exerciseName: name,
      muscleGroup: group,
      target: 'chest',
      setList: List.filled(sets, WorkoutSet(reps: reps, weight: weight)),
      date: date,
    );

void main() {
  // Thursday evening.
  final now = DateTime(2026, 12, 3, 18);
  final logs = [
    _log('a', DateTime(2026, 12, 3, 9)),
    _log('b', DateTime(2026, 12, 2, 9), group: 'Back', name: 'Row', weight: 60),
    _log('c', DateTime(2026, 12, 1, 9), weight: 70),
    _log('d', DateTime(2026, 11, 29, 9), group: 'Legs', name: 'Squat', weight: 0),
  ];

  group('ProgressCalculator', () {
    final summary = ProgressCalculator.summarize(
      workouts: logs,
      weights: [
        WeightEntry(weight: 80, height: 180, bmi: 24.7, date: DateTime(2026, 11, 1)),
        WeightEntry(weight: 78, height: 180, bmi: 24.1, date: DateTime(2026, 12, 1)),
      ],
      weeklyGoal: 4,
      now: now,
    );

    test('counts streak and active days this week', () {
      expect(summary.streak, 3);
      expect(summary.activeDaysThisWeek, 3);
      expect(summary.weeklyGoalProgress, 0.75);
    });

    test('builds last 7 day series ending today', () {
      expect(summary.last7Labels.last, 'Thu');
      expect(summary.last7Volume.last, 1500);
      // Body-weight work counts each rep as 1.
      expect(summary.last7Volume[2], 30);
    });

    test('muscle split, records and weight change', () {
      expect(summary.muscleSplit['Chest'], 2);
      expect(summary.records.first.weight, 70);
      expect(summary.records.length, 2);
      expect(summary.weightChange, -2);
      expect(summary.activity.length, 84);
    });

    test('streak still counts when today has no workout yet', () {
      final s = ProgressCalculator.summarize(
        workouts: logs.skip(1).toList(),
        weights: const [],
        weeklyGoal: 3,
        now: now,
      );
      expect(s.streak, 2);
    });

    test('handles no data', () {
      final s = ProgressCalculator.summarize(
        workouts: const [],
        weights: const [],
        weeklyGoal: 0,
        now: now,
      );
      expect(s.streak, 0);
      expect(s.weeklyGoal, 1);
      expect(s.hasWorkouts, isFalse);
    });
  });

  group('BMI', () {
    test('calculates and categorises', () {
      final bmi = ProfileBloc.calculateBmi(70, 175);
      expect(bmi, closeTo(22.86, 0.01));
      expect(ProfileBloc.categoryFor(bmi), 'Normal');
      expect(ProfileBloc.categoryFor(17), 'Underweight');
      expect(ProfileBloc.categoryFor(27), 'Overweight');
      expect(ProfileBloc.categoryFor(32), 'Obese');
    });
  });

  group('MuscleGroups', () {
    test('maps free-exercise-db muscles to groups', () {
      expect(MuscleGroups.groupFor('lats'), 'Back');
      expect(MuscleGroups.groupFor('abdominals'), 'Abs');
      expect(MuscleGroups.groupFor('shoulders'), 'Shoulders');
      expect(MuscleGroups.groupFor('glutes'), 'Legs');
    });
  });
}
