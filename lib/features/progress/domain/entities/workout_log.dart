import 'package:equatable/equatable.dart';

/// "50 kg", "42.5 kg", "22.75 kg", or "Body weight" for 0.
String formatWeight(double weight) =>
    weight > 0 ? '${formatKg(weight)} kg' : 'Body weight';

/// Rounds to 2 decimals and drops trailing zeros: 50, 42.5, 22.75.
String formatKg(double kg) =>
    kg.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

/// One set of an exercise.
class WorkoutSet extends Equatable {
  const WorkoutSet({required this.reps, required this.weight});

  final int reps;

  /// Kilograms. 0 means body-weight.
  final double weight;

  /// Training volume in kg (reps × weight). Body-weight work counts each rep
  /// as 1 so it still shows up on the charts.
  double get volume => weight > 0 ? reps * weight : reps.toDouble();

  @override
  List<Object?> get props => [reps, weight];
}

class WorkoutLog extends Equatable {
  const WorkoutLog({
    required this.id,
    required this.exerciseName,
    required this.muscleGroup,
    required this.target,
    required this.setList,
    required this.date,
  });

  final String id;
  final String exerciseName;

  /// Group shown in charts, e.g. "Back".
  final String muscleGroup;

  /// Specific muscle, e.g. "lats".
  final String target;

  /// Every set in the order it was done.
  final List<WorkoutSet> setList;
  final DateTime date;

  int get sets => setList.length;

  /// Heaviest set; the one with more reps when weights are equal.
  WorkoutSet get bestSet => setList.fold(
        const WorkoutSet(reps: 0, weight: 0),
        (a, b) =>
            b.weight > a.weight || (b.weight == a.weight && b.reps > a.reps)
                ? b
                : a,
      );

  /// Weight and reps of the [bestSet].
  double get weight => bestSet.weight;
  int get reps => bestSet.reps;

  double get volume => setList.fold(0.0, (sum, s) => sum + s.volume);

  int get totalReps => setList.fold(0, (sum, s) => sum + s.reps);

  String get weightLabel => formatWeight(weight);

  /// "3 × 10 · 50 kg", or "3 sets · up to 65 kg" when the sets differ.
  String get summary => setList.toSet().length <= 1
      ? '$sets × $reps · $weightLabel'
      : weight > 0
          ? '$sets sets · up to $weightLabel'
          : '$sets sets · $totalReps reps · $weightLabel';

  @override
  List<Object?> get props =>
      [id, exerciseName, muscleGroup, target, setList, date];
}
