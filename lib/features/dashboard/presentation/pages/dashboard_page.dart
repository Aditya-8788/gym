import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/utils/date_utils.dart';
import 'package:gym/core/widgets/animated_counter.dart';
import 'package:gym/core/widgets/charts/animated_bar_chart.dart';
import 'package:gym/core/widgets/charts/progress_ring.dart';
import 'package:gym/core/widgets/error_view.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/core/widgets/section_card.dart';
import 'package:gym/core/widgets/skeleton.dart';
import 'package:gym/features/exercise/presentation/pages/exercise_done_page.dart';
import 'package:gym/features/exercise/presentation/pages/first_page.dart';
import 'package:gym/features/membership/presentation/bloc/active_membership_cubit.dart';
import 'package:gym/features/membership/presentation/pages/membership_page.dart';
import 'package:gym/features/progress/domain/entities/progress_summary.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';
import 'package:gym/features/progress/presentation/bloc/progress_state.dart';
import 'package:gym/features/progress/presentation/widgets/goal_dialog.dart';
import 'package:gym/features/progress/presentation/widgets/workout_log_tile.dart';

/// Home tab: today's overview, weekly goal, quick actions.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<ProgressBloc>();
    bloc.add(const ProgressRequested(silent: true));
    context.read<ActiveMembershipCubit>().load();
    await bloc.stream
        .firstWhere((s) => s.status != ProgressStatus.loading)
        .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<ProgressBloc, ProgressState>(
        builder: (context, state) {
          final summary = state.summary;
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _refresh(context),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Header(summary: summary)),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 24.h),
                  sliver: SliverList.list(
                    children: [
                      if (state.status == ProgressStatus.error &&
                          summary == null)
                        StatusView(
                          icon: Icons.cloud_off,
                          title: "Couldn't load your progress",
                          message: state.message,
                          onAction: () => context
                              .read<ProgressBloc>()
                              .add(const ProgressRequested()),
                        )
                      else if (summary == null)
                        ..._loading()
                      else
                        ..._content(context, summary),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _loading() => [
        SizedBox(height: 16.h),
        Skeleton(height: 150.h, radius: 24),
        SizedBox(height: 16.h),
        Skeleton(height: 220.h, radius: 24),
        SizedBox(height: 16.h),
        Skeleton(height: 90.h, radius: 24),
      ];

  List<Widget> _content(BuildContext context, ProgressSummary summary) {
    final tabs = HomeTabs.of(context);
    return [
      SizedBox(height: 16.h),
      FadeSlideAnimation(child: _GoalCard(summary: summary)),
      SizedBox(height: 16.h),
      FadeSlideAnimation(
        delay: 100,
        child: SectionCard(
          title: "This week",
          subtitle: "Exercises logged per day · tap a bar",
          child: AnimatedBarChart(
            values: summary.last7Exercises,
            labels: summary.last7Labels,
            highlightIndex: 6,
            valueFormatter: (v) =>
                '${v.toInt()} exercise${v.toInt() == 1 ? '' : 's'}',
          ),
        ),
      ),
      SizedBox(height: 16.h),
      FadeSlideAnimation(
        delay: 200,
        child: Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.play_circle_fill,
                label: "Start\nworkout",
                colors: const [Color(0xffFF8A3D), Color(0xffFF5E1A)],
                onTap: () => tabs?.goTo(1),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _QuickAction(
                icon: Icons.insights,
                label: "View\nprogress",
                colors: const [Color(0xff2EC4B6), Color(0xff1A9E92)],
                onTap: () => tabs?.goTo(2),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _QuickAction(
                icon: Icons.monitor_weight,
                label: "Log\nweight",
                colors: const [Color(0xff6C8CFF), Color(0xff3D5BD8)],
                onTap: () => tabs?.goTo(3),
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: 16.h),
      const FadeSlideAnimation(delay: 300, child: _MembershipBanner()),
      SizedBox(height: 16.h),
      const FadeSlideAnimation(delay: 350, child: _TipCard()),
      SizedBox(height: 16.h),
      FadeSlideAnimation(
        delay: 400,
        child: SectionCard(
          title: "Recent activity",
          trailing: summary.hasWorkouts
              ? TextButton(
                  onPressed: () => tabs?.goTo(2),
                  child: const Text("See all"),
                )
              : null,
          child: summary.hasWorkouts
              ? Column(
                  children: [
                    for (final log in summary.recent.take(3))
                      Padding(
                        padding: EdgeInsets.only(bottom: 10.h),
                        child: WorkoutLogTile(
                          log: log,
                          onTap: () => openExerciseDonePage(context, log),
                        ),
                      ),
                  ],
                )
              : Column(
                  children: [
                    const Text(
                      "No workouts yet. Open any exercise and tap "
                      "\"Log workout\" to start tracking.",
                      style: TextStyle(color: AppColors.textMuted),
                    ),
                    SizedBox(height: 12.h),
                    OutlinedButton.icon(
                      onPressed: () => tabs?.goTo(1),
                      icon: const Icon(Icons.fitness_center),
                      label: const Text("Browse exercises"),
                    ),
                  ],
                ),
        ),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.summary});

  final ProgressSummary? summary;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final rawName = user?.displayName?.trim();
    final name = (rawName == null || rawName.isEmpty)
        ? (user?.email?.split('@').first ?? 'Athlete')
        : rawName.split(' ').first;
    final s = summary;

    return Container(
      padding: EdgeInsets.fromLTRB(
        20.w,
        MediaQuery.of(context).padding.top + 18.h,
        20.w,
        26.h,
      ),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32.r)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${AppDateUtils.greeting()},",
                      style: TextStyle(color: Colors.white70, fontSize: 15.sp),
                    ),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (s != null) _StreakBadge(streak: s.streak),
            ],
          ),
          SizedBox(height: 20.h),
          Row(
            children: [
              _HeaderStat(
                label: "Workouts",
                value: (s?.totalWorkouts ?? 0).toDouble(),
              ),
              _divider(),
              _HeaderStat(
                label: "Total sets",
                value: (s?.totalSets ?? 0).toDouble(),
              ),
              _divider(),
              _HeaderStat(
                label: "Volume (kg)",
                value: s?.totalVolume ?? 0,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 34,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: Colors.white24,
      );
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          AnimatedCounter(
            value: value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 12.sp),
          ),
        ],
      ),
    );
  }
}

class _StreakBadge extends StatefulWidget {
  const _StreakBadge({required this.streak});

  final int streak;

  @override
  State<_StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<_StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.streak > 0;
    return Tooltip(
      message: active
          ? "${widget.streak} day streak - keep it going!"
          : "Log a workout to start a streak",
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            ScaleTransition(
              scale: active
                  ? Tween(begin: 0.85, end: 1.15).animate(
                      CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                    )
                  : const AlwaysStoppedAnimation(1),
              child: Icon(
                Icons.local_fire_department,
                color: active ? Colors.yellowAccent : Colors.white70,
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              "${widget.streak}",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.summary});

  final ProgressSummary summary;

  Future<void> _editGoal(BuildContext context) async {
    final goal = await showWeeklyGoalDialog(context, summary.weeklyGoal);
    if (goal != null && context.mounted) {
      context.read<ProgressBloc>().add(WeeklyGoalChanged(goal));
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = summary.activeDaysThisWeek;
    final goal = summary.weeklyGoal;
    final reached = done >= goal;
    final remaining = (goal - done).clamp(0, 7);

    return Pressable(
      scale: 0.98,
      onTap: () => _editGoal(context),
      child: SectionCard(
        child: Row(
          children: [
            ProgressRing(
              value: summary.weeklyGoalProgress,
              size: 112.w,
              strokeWidth: 12,
              color: reached ? const Color(0xff2EB872) : AppColors.primary,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "$done/$goal",
                    style: TextStyle(
                      fontSize: 24.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "days",
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 18.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Weekly goal",
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      reached
                          ? "Goal smashed this week! 🎉"
                          : "$remaining more day${remaining == 1 ? '' : 's'} "
                              "to hit your goal",
                      key: ValueKey('$done-$goal'),
                      style: TextStyle(
                        color: reached
                            ? const Color(0xff2EB872)
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Icon(Icons.edit, size: 14.sp, color: AppColors.primary),
                      SizedBox(width: 4.w),
                      Text(
                        "Tap to change goal",
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 108.h,
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: [
            BoxShadow(
              color: colors.last.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: Colors.white, size: 28.sp),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13.sp,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MembershipBanner extends StatelessWidget {
  const _MembershipBanner();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveMembershipCubit, ActiveMembershipState>(
      builder: (context, state) {
        final m = state.membership;
        final now = DateTime.now();
        final active = m != null && m.isActiveOn(now);
        return Pressable(
          scale: 0.98,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MembershipPage()),
          ),
          child: Container(
            padding: EdgeInsets.all(18.w),
            decoration: BoxDecoration(
              gradient: AppColors.darkGradient,
              borderRadius: BorderRadius.circular(24.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.workspace_premium,
                  color: Colors.amber,
                  size: 36.sp,
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        active ? "${m.planName} member" : "Go Premium",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16.sp,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        active
                            ? "${m.daysLeft(now)} days left on your plan"
                            : "Unlock trainer support and more - see plans",
                        style: TextStyle(color: Colors.white70, fontSize: 12.sp),
                      ),
                      if (active) ...[
                        SizedBox(height: 8.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 1 - m.usedFraction(now)),
                            duration: const Duration(milliseconds: 1200),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 6,
                              color: Colors.amber,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TipCard extends StatefulWidget {
  const _TipCard();

  @override
  State<_TipCard> createState() => _TipCardState();
}

class _TipCardState extends State<_TipCard> {
  static const _tips = [
    "Progressive overload: add a little weight or a rep each week.",
    "Sleep 7-9 hours - muscles grow while you rest.",
    "Warm up for 5-10 minutes before lifting heavy.",
    "Drink water before, during and after training.",
    "Control the lowering part of each rep for better gains.",
    "Consistency beats intensity. Show up, even for a short session.",
  ];

  late int _index = DateTime.now().day % _tips.length;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) => _next());
  }

  void _next() {
    if (mounted) setState(() => _index = (_index + 1) % _tips.length);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _next,
      child: SectionCard(
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lightbulb, color: Colors.amber),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0.15, 0),
                      end: Offset.zero,
                    ).animate(a),
                    child: child,
                  ),
                ),
                child: Text(
                  _tips[_index],
                  key: ValueKey(_index),
                  style: TextStyle(fontSize: 14.sp, height: 1.35),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
