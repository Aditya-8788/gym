import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/error_view.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/core/widgets/skeleton.dart';
import 'package:gym/features/exercise/data/models/exercise_model.dart';
import 'package:gym/features/exercise/presentation/bloc/exercise_bloc.dart';
import 'package:gym/features/exercise/presentation/bloc/exercise_event.dart';
import 'package:gym/features/exercise/presentation/bloc/exercise_state.dart';
import 'package:gym/features/exercise/presentation/pages/exercise_page.dart';

class MusclePage extends StatefulWidget {
  final String muscle;

  const MusclePage({
    super.key,
    required this.muscle,
  });

  @override
  State<MusclePage> createState() => _MusclePageState();
}

class _MusclePageState extends State<MusclePage> {
  final _searchController = TextEditingController();
  String _query = '';
  String _level = 'All';

  static const _levels = ['All', 'beginner', 'intermediate', 'expert'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    context.read<ExerciseBloc>().add(FetchExercisesRequested(widget.muscle));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ExerciseModel> _filter(List<ExerciseModel> all) {
    final q = _query.toLowerCase();
    return all.where((e) {
      final matchesQuery = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          e.equipment.toLowerCase().contains(q);
      final matchesLevel = _level == 'All' || e.level == _level;
      return matchesQuery && matchesLevel;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.muscle.toUpperCase(),
          style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: "Search exercise or equipment",
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: _levels.length,
              separatorBuilder: (_, _) => SizedBox(width: 8.w),
              itemBuilder: (context, i) {
                final level = _levels[i];
                final selected = level == _level;
                return ChoiceChip(
                  label: Text(
                    level == 'All'
                        ? 'All levels'
                        : level[0].toUpperCase() + level.substring(1),
                  ),
                  selected: selected,
                  onSelected: (_) => setState(() => _level = level),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textDark,
                    fontWeight: FontWeight.w600,
                  ),
                  showCheckmark: false,
                );
              },
            ),
          ),
          Expanded(
            child: BlocBuilder<ExerciseBloc, ExerciseState>(
              builder: (context, state) {
                if (state is ExerciseLoading || state is ExerciseInitial) {
                  return ListView.separated(
                    padding: EdgeInsets.all(16.w),
                    itemCount: 6,
                    separatorBuilder: (_, _) => SizedBox(height: 12.h),
                    itemBuilder: (_, _) => Skeleton(height: 84.h, radius: 18),
                  );
                }

                if (state is ExerciseError) {
                  return StatusView(
                    icon: Icons.wifi_off,
                    title: "Couldn't load exercises",
                    message: state.message,
                    onAction: _load,
                  );
                }

                if (state is ExerciseLoaded) {
                  final exercises = _filter(state.exercises);
                  if (exercises.isEmpty) {
                    return const StatusView(
                      icon: Icons.search_off,
                      title: "No exercises found",
                      message: "Try a different search or level.",
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.all(16.w),
                    itemCount: exercises.length,
                    itemBuilder: (context, index) {
                      final exercise = exercises[index];
                      return FadeSlideAnimation(
                        key: ValueKey(exercise.id + exercise.name),
                        delay: (index.clamp(0, 10)) * 50,
                        child: _ExerciseTile(exercise: exercise),
                      );
                    },
                  );
                }

                return const SizedBox();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.exercise});

  final ExerciseModel exercise;

  @override
  Widget build(BuildContext context) {
    final thumb = exercise.thumbnailUrl;
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Pressable(
        scale: 0.97,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ExercisePage(exercise: exercise),
            ),
          );
        },
        child: Container(
          padding: EdgeInsets.all(10.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            boxShadow: [
              BoxShadow(
                color: Colors.orange.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Hero(
                tag: 'exercise-img-${exercise.id}${exercise.name}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14.r),
                  child: SizedBox(
                    width: 70.w,
                    height: 64.h,
                    child: thumb == null
                        ? _placeholder()
                        : Image.network(
                            thumb,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _placeholder(),
                            loadingBuilder: (context, child, progress) =>
                                progress == null
                                    ? child
                                    : const Skeleton(height: 64, radius: 0),
                          ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Wrap(
                      spacing: 6.w,
                      children: [
                        _MiniTag(exercise.equipment),
                        if (exercise.level.isNotEmpty) _MiniTag(exercise.level),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.deepOrange,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
        color: Colors.orange.withValues(alpha: 0.12),
        child: const Icon(Icons.fitness_center, color: Colors.deepOrange),
      );
}

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.sp, color: AppColors.textMuted),
      ),
    );
  }
}
