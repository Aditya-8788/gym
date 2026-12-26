import '../../domain/entities/weight_entry.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_remote_datasource.dart';
import '../models/workout_log_model.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  ProgressRepositoryImpl(this.remoteDataSource);

  final ProgressRemoteDataSource remoteDataSource;

  @override
  Future<List<WorkoutLog>> getWorkouts() => remoteDataSource.getWorkouts();

  @override
  Future<WorkoutLog> logWorkout(WorkoutLog log) =>
      remoteDataSource.addWorkout(WorkoutLogModel.fromEntity(log));

  @override
  Future<void> deleteWorkout(String id) => remoteDataSource.deleteWorkout(id);

  @override
  Future<List<WeightEntry>> getWeightHistory() =>
      remoteDataSource.getWeightHistory();

  @override
  Future<int> getWeeklyGoal() => remoteDataSource.getWeeklyGoal();

  @override
  Future<void> setWeeklyGoal(int goal) => remoteDataSource.setWeeklyGoal(goal);
}
