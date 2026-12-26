import '../entities/weight_entry.dart';
import '../entities/workout_log.dart';

abstract class ProgressRepository {
  Future<List<WorkoutLog>> getWorkouts();
  Future<WorkoutLog> logWorkout(WorkoutLog log);
  Future<void> deleteWorkout(String id);
  Future<List<WeightEntry>> getWeightHistory();
  Future<int> getWeeklyGoal();
  Future<void> setWeeklyGoal(int goal);
}
