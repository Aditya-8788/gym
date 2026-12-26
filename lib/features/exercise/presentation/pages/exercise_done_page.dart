import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/features/exercise/data/models/exercise_model.dart';
import 'package:gym/features/exercise/presentation/bloc/exercise_bloc.dart';
import 'package:gym/features/exercise/presentation/widgets/exercise_image_animator.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/presentation/widgets/exercise_history_card.dart';

void openExerciseDonePage(BuildContext context, WorkoutLog log) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ExerciseDonePage(log: log)),
  );
}

/// A finished workout: the weight, sets and reps that were logged. How to do
/// the exercise (instructions, rest timer) lives in ExercisePage.
class ExerciseDonePage extends StatefulWidget {
  const ExerciseDonePage({super.key, required this.log});

  final WorkoutLog log;

  @override
  State<ExerciseDonePage> createState() => _ExerciseDonePageState();
}

class _ExerciseDonePageState extends State<ExerciseDonePage> {
  // Logs only store the exercise name, so its photos are looked up. The page
  // doesn't wait for them, and shows a placeholder if they can't be loaded.
  late final Future<ExerciseModel?> _exercise = context
      .read<ExerciseBloc>()
      .remoteDataSource
      .getExerciseByName(widget.log.exerciseName);

  @override
  Widget build(BuildContext context) {
    final log = widget.log;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280.h,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                log.exerciseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
                ),
              ),
              background: FutureBuilder<ExerciseModel?>(
                future: _exercise,
                builder: (context, snapshot) {
                  final urls = snapshot.data?.imageUrls ?? const <String>[];
                  return ExerciseImageAnimator(
                    key: ValueKey(urls.length),
                    urls: urls,
                  );
                },
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(20.w),
            sliver: SliverToBoxAdapter(
              child: ExerciseHistoryCard(
                exerciseName: log.exerciseName,
                selectedLogId: log.id,
                onDeleted: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
