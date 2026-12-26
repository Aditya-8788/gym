import 'package:equatable/equatable.dart';

import '../../domain/entities/workout_log.dart';

abstract class ProgressEvent extends Equatable {
  const ProgressEvent();

  @override
  List<Object?> get props => [];
}

/// Load (or reload) all progress data. [silent] keeps the current data on
/// screen instead of showing a loading state (used for pull-to-refresh).
class ProgressRequested extends ProgressEvent {
  const ProgressRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

class WorkoutLogRequested extends ProgressEvent {
  const WorkoutLogRequested(this.log);

  final WorkoutLog log;

  @override
  List<Object?> get props => [log];
}

class WorkoutDeleteRequested extends ProgressEvent {
  const WorkoutDeleteRequested(this.log);

  final WorkoutLog log;

  @override
  List<Object?> get props => [log];
}

class WeeklyGoalChanged extends ProgressEvent {
  const WeeklyGoalChanged(this.goal);

  final int goal;

  @override
  List<Object?> get props => [goal];
}

/// Clears all in-memory data (used on logout).
class ProgressReset extends ProgressEvent {
  const ProgressReset();
}
