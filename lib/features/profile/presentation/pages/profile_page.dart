import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/app_text_field.dart';
import 'package:gym/core/widgets/charts/bmi_gauge.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/core/widgets/section_card.dart';
import 'package:gym/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:gym/features/auth/presentation/bloc/auth_event.dart';
import 'package:gym/features/membership/presentation/bloc/active_membership_cubit.dart';
import 'package:gym/features/membership/presentation/pages/membership_page.dart';
import 'package:gym/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:gym/features/profile/presentation/bloc/profile_event.dart';
import 'package:gym/features/profile/presentation/bloc/profile_state.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final weightController = TextEditingController();
  final heightController = TextEditingController();

  /// Live preview while typing, before saving.
  double? _previewBmi;

  @override
  void initState() {
    super.initState();
    weightController.addListener(_updatePreview);
    heightController.addListener(_updatePreview);
    final state = context.read<ProfileBloc>().state;
    if (state is ProfileSaved) _fill(state);
  }

  void _fill(ProfileSaved state) {
    if (state.weight != null && weightController.text.isEmpty) {
      weightController.text = _trim(state.weight!);
    }
    if (state.height != null && heightController.text.isEmpty) {
      heightController.text = _trim(state.height!);
    }
  }

  String _trim(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  void _updatePreview() {
    final w = double.tryParse(weightController.text.trim());
    final h = double.tryParse(heightController.text.trim());
    final bmi = (w != null && h != null && w > 0 && h > 50)
        ? ProfileBloc.calculateBmi(w, h)
        : null;
    if (bmi != _previewBmi) setState(() => _previewBmi = bmi);
  }

  void saveProfile() {
    FocusScope.of(context).unfocus();
    final weight = double.tryParse(weightController.text.trim());
    final height = double.tryParse(heightController.text.trim());

    if (weight == null || height == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter valid weight and height")),
      );
      return;
    }

    context.read<ProfileBloc>().add(
          SaveProfileRequested(weight: weight, height: height),
        );
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text("Log out?"),
        content: const Text("You can log back in any time."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Log out"),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      context.read<AuthBloc>().add(AuthLogoutRequested());
    }
  }

  @override
  void dispose() {
    weightController.dispose();
    heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ProfileSaved) {
          _fill(state);
          if (state.justSaved) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("BMI saved - weight chart updated")),
            );
            // Refresh charts so the new weight shows on the Progress tab.
            context
                .read<ProgressBloc>()
                .add(const ProgressRequested(silent: true));
          }
        } else if (state is ProfileError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            "Profile & BMI",
            style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: "Log out",
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 30.h),
          children: [
            const FadeSlideAnimation(child: _UserHeader()),
            SizedBox(height: 16.h),
            const FadeSlideAnimation(delay: 80, child: _MembershipCard()),
            SizedBox(height: 16.h),
            FadeSlideAnimation(
              delay: 160,
              child: SectionCard(
                title: "BMI Calculator",
                subtitle: "Every save is added to your weight chart",
                child: Column(
                  children: [
                    AppTextField(
                      controller: weightController,
                      label: "Weight",
                      suffixText: "kg",
                      icon: Icons.monitor_weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: 16.h),
                    AppTextField(
                      controller: heightController,
                      label: "Height",
                      suffixText: "cm",
                      icon: Icons.height,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => saveProfile(),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      child: _previewBmi == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: EdgeInsets.only(top: 12.h),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.bolt,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    "Preview: ${_previewBmi!.toStringAsFixed(1)} "
                                    "(${ProfileBloc.categoryFor(_previewBmi!)})",
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    SizedBox(height: 18.h),
                    BlocBuilder<ProfileBloc, ProfileState>(
                      builder: (context, state) {
                        return SizedBox(
                          height: 55.h,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed:
                                state is ProfileLoading ? null : saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                            ),
                            child: state is ProfileLoading
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : Text(
                                    "Calculate & Save",
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),
            BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.95, end: 1.0).animate(a),
                      child: child,
                    ),
                  ),
                  child: state is ProfileSaved
                      ? _BmiResult(
                          key: ValueKey(state.bmi),
                          bmi: state.bmi,
                          category: state.bmiCategory,
                        )
                      : const SizedBox.shrink(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _UserHeader extends StatelessWidget {
  const _UserHeader();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = (user?.displayName?.trim().isNotEmpty ?? false)
        ? user!.displayName!.trim()
        : "Gym member";
    final email = user?.email ?? "";
    final initial = name.isNotEmpty ? name[0].toUpperCase() : "G";

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30.r,
            backgroundColor: Colors.white,
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 26.sp,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white70, fontSize: 13.sp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MembershipCard extends StatelessWidget {
  const _MembershipCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveMembershipCubit, ActiveMembershipState>(
      builder: (context, state) {
        final now = DateTime.now();
        final m = state.membership;
        final active = m != null && m.isActiveOn(now);
        return Pressable(
          scale: 0.98,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MembershipPage()),
          ),
          child: SectionCard(
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    color: Colors.amber,
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active ? m.planName : "No active membership",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        active
                            ? "Expires in ${m.daysLeft(now)} days"
                            : m != null
                                ? "Your ${m.planName} plan has expired"
                                : "Tap to view membership plans",
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BmiResult extends StatelessWidget {
  const _BmiResult({super.key, required this.bmi, required this.category});

  final double bmi;
  final String category;

  static const _ranges = [
    ("Under", "< 18.5", Color(0xff3D7DD8)),
    ("Normal", "18.5-25", Color(0xff2EB872)),
    ("Over", "25-30", Color(0xffFFA62B)),
    ("Obese", "30+", Color(0xffE5383B)),
  ];

  String get _advice {
    if (bmi < 18.5) {
      return "Focus on strength training and a calorie surplus with plenty of protein.";
    }
    if (bmi < 25) {
      return "You're in the healthy range - keep training consistently!";
    }
    if (bmi < 30) {
      return "Mix strength work with cardio and watch portion sizes.";
    }
    return "Start with low-impact cardio and strength work; consider talking to a doctor.";
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.bmiColor(bmi);
    return SectionCard(
      title: "Your BMI",
      child: Column(
        children: [
          BmiGauge(bmi: bmi, width: 240.w),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: bmi),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              v.toStringAsFixed(1),
              style: TextStyle(
                fontSize: 40.sp,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              category,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 15.sp,
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            _advice,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              for (final (label, range, c) in _ranges)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: c,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        range,
                        style: TextStyle(
                          fontSize: 10.sp,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
