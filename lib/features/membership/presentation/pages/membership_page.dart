import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/error_view.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/skeleton.dart';

import '../bloc/active_membership_cubit.dart';
import '../bloc/membership_bloc.dart';
import '../bloc/membership_event.dart';
import '../bloc/membership_state.dart';
import '../widgets/membership_card.dart';

class MembershipPage extends StatefulWidget {
  const MembershipPage({super.key});

  @override
  State<MembershipPage> createState() => _MembershipPageState();
}

class _MembershipPageState extends State<MembershipPage> {
  @override
  void initState() {
    super.initState();
    context.read<MembershipBloc>().add(LoadMembershipPlans());
    context.read<ActiveMembershipCubit>().load();
  }

  Future<void> _refresh() async {
    final bloc = context.read<MembershipBloc>();
    bloc.add(LoadMembershipPlans());
    context.read<ActiveMembershipCubit>().load();
    await bloc.stream
        .firstWhere((s) => s is! MembershipLoading)
        .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Membership Plans")),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: BlocBuilder<MembershipBloc, MembershipState>(
          builder: (context, state) {
            if (state is MembershipLoading || state is MembershipInitial) {
              return ListView(
                padding: EdgeInsets.all(16.w),
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    Skeleton(height: 220.h, radius: 24),
                    SizedBox(height: 16.h),
                  ],
                ],
              );
            }

            if (state is MembershipError) {
              return ListView(
                children: [
                  SizedBox(height: 80.h),
                  StatusView(
                    icon: Icons.cloud_off,
                    title: "Couldn't load plans",
                    message: state.message,
                    onAction: () => context
                        .read<MembershipBloc>()
                        .add(LoadMembershipPlans()),
                  ),
                ],
              );
            }

            if (state is MembershipLoaded) {
              if (state.plans.isEmpty) {
                return ListView(
                  children: [
                    SizedBox(height: 80.h),
                    const StatusView(
                      icon: Icons.workspace_premium,
                      title: "No plans available",
                      message: "Add documents to the 'membership_plans' "
                          "collection in Firestore to show plans here.",
                    ),
                  ],
                );
              }
              final popularIndex = state.plans.length >= 3 ? 1 : -1;
              return ListView(
                padding: EdgeInsets.all(16.w),
                children: [
                  const FadeSlideAnimation(child: _CurrentPlanBanner()),
                  SizedBox(height: 16.h),
                  for (var i = 0; i < state.plans.length; i++)
                    FadeSlideAnimation(
                      delay: 100 + i * 120,
                      child: MembershipCard(
                        plan: state.plans[i],
                        highlighted: i == popularIndex,
                      ),
                    ),
                ],
              );
            }

            return const SizedBox();
          },
        ),
      ),
    );
  }
}

class _CurrentPlanBanner extends StatelessWidget {
  const _CurrentPlanBanner();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveMembershipCubit, ActiveMembershipState>(
      builder: (context, state) {
        final m = state.membership;
        final now = DateTime.now();
        if (m == null || !m.isActiveOn(now)) {
          return Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "You don't have an active membership. Pick a plan below.",
                  ),
                ),
              ],
            ),
          );
        }
        return Container(
          padding: EdgeInsets.all(18.w),
          decoration: BoxDecoration(
            gradient: AppColors.darkGradient,
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified, color: Colors.amber),
                  SizedBox(width: 8.w),
                  Text(
                    "Active: ${m.planName}",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16.sp,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    "${m.daysLeft(now)} days left",
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1 - m.usedFraction(now)),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => LinearProgressIndicator(
                    value: v,
                    minHeight: 8,
                    color: Colors.amber,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                "Buying a plan now extends your current membership.",
                style: TextStyle(color: Colors.white60, fontSize: 12.sp),
              ),
            ],
          ),
        );
      },
    );
  }
}
