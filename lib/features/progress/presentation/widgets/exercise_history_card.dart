import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/utils/date_utils.dart';
import 'package:gym/core/widgets/section_card.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_state.dart';
import 'package:gym/features/progress/presentation/widgets/delete_workout.dart';

/// What the user logged for one exercise: weight, sets, reps and volume of
/// the workout [selectedLogId] (or the latest one), then earlier sessions.
/// Takes no space when the exercise has never been logged.
class ExerciseHistoryCard extends StatelessWidget {
  const ExerciseHistoryCard({
    super.key,
    required this.exerciseName,
    this.selectedLogId,
    this.onDeleted,
  });

  final String exerciseName;
  final String? selectedLogId;

  /// Called after the user deletes the shown workout.
  final VoidCallback? onDeleted;

  static const _maxOthers = 5;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProgressBloc, ProgressState>(
      builder: (context, state) {
        final logs = [
          for (final w in state.summary?.workouts ?? const <WorkoutLog>[])
            if (w.exerciseName == exerciseName) w,
        ];
        if (logs.isEmpty) return const SizedBox.shrink();

        final selected = logs.where((l) => l.id == selectedLogId).firstOrNull;
        final log = selected ?? logs.first;
        final others = logs.where((l) => l.id != log.id).take(_maxOthers);
        // Sets with different reps or weights are listed one by one.
        final varied = log.setList.toSet().length > 1;
        final best = logs.reduce((a, b) => b.weight > a.weight ? b : a);

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: SectionCard(
            title: selected != null ? "This workout" : "Your last workout",
            subtitle: AppDateUtils.friendly(log.date),
            trailing: IconButton(
              tooltip: "Delete workout",
              onPressed: () {
                deleteWorkoutWithUndo(context, log);
                onDeleted?.call();
              },
              icon: const Icon(Icons.delete_outline),
              color: AppColors.textMuted,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Stat(varied ? "Top weight" : "Weight", log.weightLabel),
                    _Stat("Sets", '${log.sets}'),
                    _Stat(
                      varied ? "Total reps" : "Reps",
                      '${varied ? log.totalReps : log.reps}',
                    ),
                    _Stat(
                      "Volume",
                      '${log.volume.toStringAsFixed(0)} '
                          '${log.weight > 0 ? 'kg' : 'reps'}',
                    ),
                  ],
                ),
                if (varied) ...[
                  const SizedBox(height: 14),
                  for (final (i, set) in log.setList.indexed)
                    _SetRow(number: i + 1, set: set),
                ],
                if (best.weight > 0) ...[
                  const SizedBox(height: 14),
                  Text(
                    "Personal best: ${best.weightLabel} × ${best.reps} reps",
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (others.isNotEmpty) ...[
                  const Divider(height: 28),
                  const Text(
                    "Other sessions",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  for (final other in others)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(AppDateUtils.friendly(other.date)),
                          ),
                          Text(
                            other.summary,
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({required this.number, required this.set});

  final int number;
  final WorkoutSet set;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.bold);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Set $number",
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
          Expanded(child: Text("${set.reps} reps", style: bold)),
          Text(formatWeight(set.weight), style: bold),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
