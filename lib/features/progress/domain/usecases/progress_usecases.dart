import '../entities/progress_summary.dart';
import '../entities/workout_log.dart';
import '../progress_calculator.dart';
import '../repositories/progress_repository.dart';

class GetProgressSummary {
  const GetProgressSummary(this.repository);

  final ProgressRepository repository;

  Future<ProgressSummary> call() async {
    final (workouts, weights, goal) = await (
      repository.getWorkouts(),
      repository.getWeightHistory(),
      repository.getWeeklyGoal(),
    ).wait;
    return ProgressCalculator.summarize(
      workouts: workouts,
      weights: weights,
      weeklyGoal: goal,
    );
  }
}

class LogWorkout {
  const LogWorkout(this.repository);

  final ProgressRepository repository;

  Future<WorkoutLog> call(WorkoutLog log) => repository.logWorkout(log);
}

class DeleteWorkout {
  const DeleteWorkout(this.repository);

  final ProgressRepository repository;

  Future<void> call(String id) => repository.deleteWorkout(id);
}

class UpdateWeeklyGoal {
  const UpdateWeeklyGoal(this.repository);

  final ProgressRepository repository;

  Future<void> call(int goal) => repository.setWeeklyGoal(goal);
}
