import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/constants/muscle_groups.dart';
import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/muscle_icon.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/features/exercise/presentation/pages/specific_muscle_page.dart';

/// Exercises tab: pick a muscle group.
class MuscleGridPage extends StatelessWidget {
  const MuscleGridPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.of(context).size.width > 600;
    final groups = MuscleGroups.all;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Select Muscle",
          style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
        ),
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(20.w),
        itemCount: groups.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: isTablet ? 3 : 2,
          crossAxisSpacing: 16.w,
          mainAxisSpacing: 16.h,
          childAspectRatio: 1,
        ),
        itemBuilder: (context, index) {
          final group = groups[index];
          return FadeSlideAnimation(
            delay: index * 80,
            child: Pressable(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SpecificMusclePage(muscle: group.name),
                  ),
                );
              },
              child: Hero(
                tag: 'muscle-${group.name}',
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22.r),
                      gradient: AppColors.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -18,
                          bottom: -18,
                          child: MuscleIcon(
                            group.name,
                            size: 90.sp,
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              MuscleIcon(
                                group.name,
                                size: 68.sp,
                                color: Colors.white,
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                group.name,
                                style: TextStyle(
                                  fontSize: 21.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                "${group.targets.length} area${group.targets.length == 1 ? '' : 's'}",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}
