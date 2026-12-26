import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/progress_summary.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/progress_calculator.dart';
import '../../domain/usecases/progress_usecases.dart';
import 'progress_event.dart';
import 'progress_state.dart';

class ProgressBloc extends Bloc<ProgressEvent, ProgressState> {
  ProgressBloc({
    required this.getProgressSummary,
    required this.logWorkout,
    required this.deleteWorkout,
    required this.updateWeeklyGoal,
  }) : super(const ProgressState()) {
    on<ProgressRequested>(_onRequested);
    on<WorkoutLogRequested>(_onLog);
    on<WorkoutDeleteRequested>(_onDelete);
    on<WeeklyGoalChanged>(_onGoalChanged);
    on<ProgressReset>((_, emit) => emit(const ProgressState()));
  }

  final GetProgressSummary getProgressSummary;
  final LogWorkout logWorkout;
  final DeleteWorkout deleteWorkout;
  final UpdateWeeklyGoal updateWeeklyGoal;

  Future<void> _onRequested(
    ProgressRequested event,
    Emitter<ProgressState> emit,
  ) async {
    if (!event.silent || state.summary == null) {
      emit(state.copyWith(status: ProgressStatus.loading));
    }
    try {
      final summary = await getProgressSummary();
      // newAction makes every refresh a distinct state, so pull-to-refresh
      // always completes even when nothing changed.
      emit(
        state.copyWith(
          status: ProgressStatus.loaded,
          summary: summary,
          newAction: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: state.summary == null
              ? ProgressStatus.error
              : ProgressStatus.loaded,
          message: _clean(e),
          action: state.summary == null ? null : ProgressAction.failed,
          newAction: state.summary != null,
        ),
      );
    }
  }

  Future<void> _onLog(
    WorkoutLogRequested event,
    Emitter<ProgressState> emit,
  ) async {
    try {
      final saved = await logWorkout(event.log);
      final current = state.summary;
      if (current == null) {
        add(const ProgressRequested());
        emit(state.copyWith(action: ProgressAction.workoutLogged, newAction: true));
        return;
      }
      emit(
        state.copyWith(
          status: ProgressStatus.loaded,
          summary: _recompute([saved, ...current.workouts]),
          action: ProgressAction.workoutLogged,
          newAction: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          message: _clean(e),
          action: ProgressAction.failed,
          newAction: true,
        ),
      );
    }
  }

  Future<void> _onDelete(
    WorkoutDeleteRequested event,
    Emitter<ProgressState> emit,
  ) async {
    final current = state.summary;
    if (current == null) return;
    // Optimistic update - remove immediately, restore if Firestore fails.
    emit(
      state.copyWith(
        summary: _recompute(
          current.workouts.where((w) => w.id != event.log.id).toList(),
        ),
        action: ProgressAction.workoutDeleted,
        newAction: true,
      ),
    );
    try {
      await deleteWorkout(event.log.id);
    } catch (e) {
      emit(
        state.copyWith(
          summary: current,
          message: _clean(e),
          action: ProgressAction.failed,
          newAction: true,
        ),
      );
    }
  }

  Future<void> _onGoalChanged(
    WeeklyGoalChanged event,
    Emitter<ProgressState> emit,
  ) async {
    final current = state.summary;
    try {
      await updateWeeklyGoal(event.goal);
      if (current != null) {
        emit(
          state.copyWith(
            summary: _recompute(current.workouts, goal: event.goal),
            action: ProgressAction.goalUpdated,
            newAction: true,
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          message: _clean(e),
          action: ProgressAction.failed,
          newAction: true,
        ),
      );
    }
  }

  ProgressSummary _recompute(List<WorkoutLog> workouts, {int? goal}) {
    final current = state.summary!;
    return ProgressCalculator.summarize(
      workouts: workouts,
      weights: current.weights,
      weeklyGoal: goal ?? current.weeklyGoal,
    );
  }

  String _clean(Object e) {
    final text = e.toString();
    if (text.contains('permission-denied')) {
      return 'Firestore denied access. Check your security rules.';
    }
    if (text.contains('unavailable') || text.contains('network')) {
      return 'You appear to be offline. Please try again.';
    }
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
}
