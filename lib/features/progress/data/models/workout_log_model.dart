import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/workout_log.dart';

class WorkoutLogModel extends WorkoutLog {
  const WorkoutLogModel({
    required super.id,
    required super.exerciseName,
    required super.muscleGroup,
    required super.target,
    required super.setList,
    required super.date,
  });

  factory WorkoutLogModel.fromEntity(WorkoutLog log) => WorkoutLogModel(
        id: log.id,
        exerciseName: log.exerciseName,
        muscleGroup: log.muscleGroup,
        target: log.target,
        setList: log.setList,
        date: log.date,
      );

  factory WorkoutLogModel.fromMap(Map<String, dynamic> map, String id) {
    final rawDate = map['date'];
    return WorkoutLogModel(
      id: id,
      exerciseName: map['exerciseName'] ?? '',
      muscleGroup: map['muscleGroup'] ?? 'Other',
      target: map['target'] ?? '',
      setList: _readSets(map),
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }

  static List<WorkoutSet> _readSets(Map<String, dynamic> map) {
    WorkoutSet read(Map<dynamic, dynamic> m) => WorkoutSet(
          reps: (m['reps'] as num?)?.toInt() ?? 0,
          weight: (m['weight'] as num?)?.toDouble() ?? 0,
        );

    final details = map['setDetails'];
    if (details is List) return details.whereType<Map>().map(read).toList();
    // Older workouts store one reps/weight shared by all their sets.
    return List.filled((map['sets'] as num?)?.toInt() ?? 0, read(map));
  }

  Map<String, dynamic> toMap() => {
        'exerciseName': exerciseName,
        'muscleGroup': muscleGroup,
        'target': target,
        'setDetails': [
          for (final s in setList) {'reps': s.reps, 'weight': s.weight},
        ],
        // Summary of the sets, in the format of older workouts.
        'sets': sets,
        'reps': reps,
        'weight': weight,
        'volume': volume,
        'date': Timestamp.fromDate(date),
      };

  WorkoutLogModel copyWithId(String newId) => WorkoutLogModel(
        id: newId,
        exerciseName: exerciseName,
        muscleGroup: muscleGroup,
        target: target,
        setList: setList,
        date: date,
      );
}
