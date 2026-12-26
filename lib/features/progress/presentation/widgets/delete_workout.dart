import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';

/// Deletes [log] and shows a snackbar that lets the user undo it.
void deleteWorkoutWithUndo(BuildContext context, WorkoutLog log) {
  final bloc = context.read<ProgressBloc>();
  bloc.add(WorkoutDeleteRequested(log));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text("Deleted ${log.exerciseName}"),
        // Snackbars with an action stay until dismissed by default.
        persist: false,
        action: SnackBarAction(
          label: "UNDO",
          onPressed: () => bloc.add(WorkoutLogRequested(log)),
        ),
      ),
    );
}
