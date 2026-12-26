import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/rest_timer.dart';
import 'package:gym/core/widgets/section_card.dart';
import 'package:gym/features/exercise/data/models/exercise_model.dart';
import 'package:gym/features/exercise/presentation/widgets/exercise_image_animator.dart';
import 'package:gym/features/progress/presentation/widgets/exercise_history_card.dart';
import 'package:gym/features/progress/presentation/widgets/log_workout_sheet.dart';

class ExercisePage extends StatefulWidget {
  final ExerciseModel exercise;

  const ExercisePage({
    super.key,
    required this.exercise,
  });

  @override
  State<ExercisePage> createState() => _ExercisePageState();
}

class _ExercisePageState extends State<ExercisePage> {
  final Set<int> _doneSteps = {};

  ExerciseModel get exercise => widget.exercise;

  @override
  Widget build(BuildContext context) {
    final steps = exercise.instructions;
    final progress = steps.isEmpty ? 0.0 : _doneSteps.length / steps.length;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showLogWorkoutSheet(
          context,
          exerciseName: exercise.name,
          target: exercise.target,
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task),
        label: const Text(
          "Log workout",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 280.h,
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.fadeTitle,
              ],
              title: Text(
                exercise.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
                ),
              ),
              background: Hero(
                tag: 'exercise-img-${exercise.id}${exercise.name}',
                child: ExerciseImageAnimator(urls: exercise.imageUrls),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 100.h),
            sliver: SliverList.list(
              children: [
                ExerciseHistoryCard(exerciseName: exercise.name),
                FadeSlideAnimation(
                  child: Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      _InfoChip(Icons.category, "Type", exercise.bodyPart),
                      _InfoChip(Icons.adjust, "Target", exercise.target),
                      _InfoChip(Icons.handyman, "Equipment", exercise.equipment),
                      if (exercise.level.isNotEmpty)
                        _InfoChip(Icons.trending_up, "Level", exercise.level),
                      if (exercise.force.isNotEmpty)
                        _InfoChip(Icons.compare_arrows, "Force", exercise.force),
                      if (exercise.mechanic.isNotEmpty)
                        _InfoChip(Icons.settings, "Mechanic", exercise.mechanic),
                    ],
                  ),
                ),
                if (exercise.secondaryMuscles.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Text(
                    "Also works: ${exercise.secondaryMuscles.join(', ')}",
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                SizedBox(height: 20.h),
                const FadeSlideAnimation(
                  delay: 100,
                  child: SectionCard(
                    title: "Rest timer",
                    subtitle: "Take a breather between sets",
                    child: RestTimer(),
                  ),
                ),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Instructions",
                        style: TextStyle(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    if (steps.isNotEmpty)
                      Text(
                        "${_doneSteps.length}/${steps.length} done",
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.sp,
                        ),
                      ),
                  ],
                ),
                if (steps.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: progress),
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        color: AppColors.primary,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    "Tap a step to tick it off as you go.",
                    style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
                  ),
                ],
                SizedBox(height: 12.h),
                if (steps.isEmpty)
                  Text(
                    "No instructions available",
                    style: TextStyle(fontSize: 16.sp, color: Colors.black54),
                  )
                else
                  ...steps.asMap().entries.map(
                        (entry) => FadeSlideAnimation(
                          delay: entry.key * 80,
                          child: _StepTile(
                            index: entry.key,
                            text: entry.value,
                            done: _doneSteps.contains(entry.key),
                            onTap: () => setState(() {
                              if (!_doneSteps.remove(entry.key)) {
                                _doneSteps.add(entry.key);
                              }
                            }),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.icon, this.title, this.value);

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16.sp, color: AppColors.primary),
          SizedBox(width: 6.w),
          Text(
            "$title: ",
            style: TextStyle(fontSize: 12.sp, color: AppColors.textMuted),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.index,
    required this.text,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String text;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: done ? const Color(0xffEFFAF3) : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: done ? const Color(0xff2EB872) : Colors.transparent,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withValues(alpha: 0.12),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: CircleAvatar(
                key: ValueKey(done),
                radius: 14.r,
                backgroundColor:
                    done ? const Color(0xff2EB872) : Colors.deepOrange,
                child: done
                    ? Icon(Icons.check, color: Colors.white, size: 16.sp)
                    : Text(
                        "${index + 1}",
                        style: TextStyle(color: Colors.white, fontSize: 12.sp),
                      ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: TextStyle(
                  fontSize: 15.sp,
                  color: done ? Colors.black45 : Colors.black87,
                  height: 1.4,
                  decoration:
                      done ? TextDecoration.lineThrough : TextDecoration.none,
                ),
                child: Text(text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
