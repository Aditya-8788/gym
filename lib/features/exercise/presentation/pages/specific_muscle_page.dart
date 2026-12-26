import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/constants/muscle_groups.dart';
import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/muscle_icon.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/features/exercise/presentation/pages/muscle_page.dart';

class SpecificMusclePage extends StatelessWidget {
  final String muscle;

  const SpecificMusclePage({
    super.key,
    required this.muscle,
  });

  List<String> getSubMuscles() =>
      MuscleGroups.byName(muscle)?.targets ?? const [];

  @override
  Widget build(BuildContext context) {
    final subMuscles = getSubMuscles();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 170.h,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                muscle,
                style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold),
              ),
              background: Hero(
                tag: 'muscle-$muscle',
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: Align(
                    alignment: const Alignment(0.8, 0.2),
                    child: MuscleIcon(
                      muscle,
                      size: 110.sp,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(20.w),
            sliver: SliverList.builder(
              itemCount: subMuscles.length,
              itemBuilder: (context, index) {
                return FadeSlideAnimation(
                  delay: index * 100,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: Pressable(
                      scale: 0.97,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                MusclePage(muscle: subMuscles[index]),
                          ),
                        );
                      },
                      child: Card(
                        elevation: 5,
                        shadowColor: Colors.orange.withValues(alpha: 0.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(18.w),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    Colors.orange.withValues(alpha: 0.15),
                                child: Text(
                                  "${index + 1}",
                                  style: const TextStyle(
                                    color: Colors.deepOrange,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Expanded(
                                child: Text(
                                  subMuscles[index].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 17.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.deepOrange,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
