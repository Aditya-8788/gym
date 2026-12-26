import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/utils/date_utils.dart';
import 'package:gym/core/widgets/animated_counter.dart';
import 'package:gym/core/widgets/charts/animated_bar_chart.dart';
import 'package:gym/core/widgets/charts/animated_line_chart.dart';
import 'package:gym/core/widgets/charts/donut_chart.dart';
import 'package:gym/core/widgets/error_view.dart';
import 'package:gym/core/widgets/fade_slide_animation.dart';
import 'package:gym/core/widgets/section_card.dart';
import 'package:gym/core/widgets/skeleton.dart';
import 'package:gym/features/exercise/presentation/pages/first_page.dart';
import 'package:gym/features/exercise/presentation/pages/exercise_done_page.dart';
import 'package:gym/features/progress/domain/entities/progress_summary.dart';
import 'package:gym/features/progress/domain/entities/workout_log.dart';
import 'package:gym/features/progress/presentation/bloc/progress_bloc.dart';
import 'package:gym/features/progress/presentation/bloc/progress_event.dart';
import 'package:gym/features/progress/presentation/bloc/progress_state.dart';
import 'package:gym/features/progress/presentation/widgets/activity_heatmap.dart';
import 'package:gym/features/progress/presentation/widgets/delete_workout.dart';
import 'package:gym/features/progress/presentation/widgets/workout_log_tile.dart';

/// Progress tab: charts of volume, muscle split, body weight, activity
/// and personal records, plus the full workout history.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<ProgressBloc>();
    bloc.add(const ProgressRequested(silent: true));
    await bloc.stream
        .firstWhere((s) => s.status != ProgressStatus.loading)
        .timeout(const Duration(seconds: 15), onTimeout: () => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Your Progress",
          style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocBuilder<ProgressBloc, ProgressState>(
        builder: (context, state) {
          final summary = state.summary;

          if (summary == null) {
            if (state.status == ProgressStatus.error) {
              return StatusView(
                icon: Icons.cloud_off,
                title: "Couldn't load your progress",
                message: state.message,
                onAction: () => context
                    .read<ProgressBloc>()
                    .add(const ProgressRequested()),
              );
            }
            return ListView(
              padding: EdgeInsets.all(18.w),
              children: [
                Skeleton(height: 80.h, radius: 24),
                SizedBox(height: 16.h),
                Skeleton(height: 260.h, radius: 24),
                SizedBox(height: 16.h),
                Skeleton(height: 260.h, radius: 24),
              ],
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _refresh(context),
            child: _ProgressContent(summary: summary),
          );
        },
      ),
    );
  }
}

class _ProgressContent extends StatelessWidget {
  const _ProgressContent({required this.summary});

  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final tabs = HomeTabs.of(context);

    if (!summary.hasWorkouts && summary.weights.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: 60.h),
          StatusView(
            icon: Icons.insights,
            title: "No progress yet",
            message: "Log a workout from any exercise, or save your BMI on "
                "the Profile tab, and your charts will appear here.",
            actionLabel: "Find an exercise",
            onAction: () => tabs?.goTo(1),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 30.h),
      children: [
        FadeSlideAnimation(child: _OverviewRow(summary: summary)),
        SizedBox(height: 16.h),
        if (summary.hasWorkouts) ...[
          FadeSlideAnimation(
            delay: 80,
            child: _VolumeCard(summary: summary),
          ),
          SizedBox(height: 16.h),
        ],
        FadeSlideAnimation(
          delay: 140,
          child: _WeightCard(summary: summary),
        ),
        SizedBox(height: 16.h),
        if (summary.muscleSplit.isNotEmpty) ...[
          FadeSlideAnimation(
            delay: 200,
            child: SectionCard(
              title: "Muscle split",
              subtitle: "Exercises per muscle group · last 30 days",
              child: Center(
                child: DonutChart(
                  centerLabel: "exercises",
                  segments: [
                    for (final (i, e) in summary.muscleSplit.entries.indexed)
                      DonutSegment(
                        label: e.key,
                        value: e.value.toDouble(),
                        color: AppColors
                            .chartPalette[i % AppColors.chartPalette.length],
                      ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),
        ],
        if (summary.hasWorkouts) ...[
          FadeSlideAnimation(
            delay: 260,
            child: SectionCard(
              title: "Consistency",
              subtitle: "Last 12 weeks",
              child: ActivityHeatmap(activity: summary.activity),
            ),
          ),
          SizedBox(height: 16.h),
        ],
        if (summary.records.isNotEmpty) ...[
          FadeSlideAnimation(
            delay: 320,
            child: _RecordsCard(records: summary.records),
          ),
          SizedBox(height: 16.h),
        ],
        if (summary.hasWorkouts)
          FadeSlideAnimation(
            delay: 380,
            child: _HistoryCard(workouts: summary.recent),
          ),
      ],
    );
  }
}

class _OverviewRow extends StatelessWidget {
  const _OverviewRow({required this.summary});

  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatTile(
          icon: Icons.local_fire_department,
          color: const Color(0xffFF6B2C),
          value: summary.streak.toDouble(),
          label: "Day streak",
        ),
        SizedBox(width: 10.w),
        _StatTile(
          icon: Icons.calendar_today,
          color: const Color(0xff2EC4B6),
          value: summary.activeDaysThisWeek.toDouble(),
          label: "Days this week",
        ),
        SizedBox(width: 10.w),
        _StatTile(
          icon: Icons.emoji_events,
          color: const Color(0xffFFB703),
          value: summary.records.length.toDouble(),
          label: "Records",
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final double value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            SizedBox(height: 6.h),
            AnimatedCounter(
              value: value,
              style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.sp, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _VolumeCard extends StatefulWidget {
  const _VolumeCard({required this.summary});

  final ProgressSummary summary;

  @override
  State<_VolumeCard> createState() => _VolumeCardState();
}

class _VolumeCardState extends State<_VolumeCard> {
  bool _month = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final values = _month ? s.last30Volume : s.last7Volume;
    // For 30 days only label every 5th bar so text never overlaps.
    final labels = _month
        ? [
            for (var i = 0; i < s.last30Labels.length; i++)
              i % 5 == 4 || i == s.last30Labels.length - 1
                  ? s.last30Labels[i].split(' ').first
                  : '',
          ]
        : s.last7Labels;
    final total = values.fold<double>(0, (a, b) => a + b);

    return SectionCard(
      title: "Training volume",
      subtitle: "sets × reps × kg · tap or drag across bars",
      trailing: SegmentedButton<bool>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.primary,
          selectedForegroundColor: Colors.white,
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        segments: const [
          ButtonSegment(value: false, label: Text("7D")),
          ButtonSegment(value: true, label: Text("30D")),
        ],
        selected: {_month},
        onSelectionChanged: (v) => setState(() => _month = v.first),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedCounter(
                key: ValueKey(_month),
                value: total,
                style: TextStyle(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(width: 6.w),
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: Text(
                  "kg in the last ${_month ? 30 : 7} days",
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          AnimatedBarChart(
            values: values,
            labels: labels,
            highlightIndex: values.length - 1,
            valueFormatter: (v) => "${v.toStringAsFixed(0)} kg",
          ),
        ],
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.summary});

  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final weights = summary.weights;
    final change = summary.weightChange;
    final latest = summary.latestWeight;

    return SectionCard(
      title: "Body weight",
      subtitle: weights.isEmpty
          ? "Save your BMI to start tracking"
          : "${weights.length} check-in${weights.length == 1 ? '' : 's'} · drag to scrub",
      trailing: change == null
          ? null
          : Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: (change <= 0
                        ? const Color(0xff2EB872)
                        : const Color(0xffFFA62B))
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    change <= 0 ? Icons.trending_down : Icons.trending_up,
                    size: 16,
                    color: change <= 0
                        ? const Color(0xff2EB872)
                        : const Color(0xffFFA62B),
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    "${change > 0 ? '+' : ''}${change.toStringAsFixed(1)} kg",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
      child: weights.isEmpty
          ? Row(
              children: [
                const Expanded(
                  child: Text(
                    "Your weight trend will be charted here each time you "
                    "calculate your BMI.",
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
                TextButton(
                  onPressed: () => HomeTabs.of(context)?.goTo(3),
                  child: const Text("Add weight"),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (latest != null)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: latest.weight.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const TextSpan(
                          text: "  kg now",
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: 8.h),
                AnimatedLineChart(
                  values: weights.map((w) => w.weight).toList(),
                  labels: weights
                      .map((w) => AppDateUtils.shortDate(w.date))
                      .toList(),
                  unit: "kg",
                  color: const Color(0xff3D7DD8),
                ),
              ],
            ),
    );
  }
}

class _RecordsCard extends StatelessWidget {
  const _RecordsCard({required this.records});

  final List<PersonalRecord> records;

  static const _medals = [
    Color(0xffFFB703),
    Color(0xffA8B2BD),
    Color(0xffCD7F32),
  ];

  @override
  Widget build(BuildContext context) {
    final best = records.first.weight;
    return SectionCard(
      title: "Personal records",
      subtitle: "Heaviest weight per exercise",
      child: Column(
        children: [
          for (final (i, r) in records.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Row(
                children: [
                  Icon(
                    Icons.emoji_events,
                    color: i < 3 ? _medals[i] : AppColors.textMuted,
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.exerciseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SizedBox(height: 4.h),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: r.weight / best),
                            duration: Duration(milliseconds: 800 + i * 150),
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 6,
                              color: i < 3 ? _medals[i] : AppColors.primary,
                              backgroundColor: AppColors.grid,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Text(
                    formatWeight(r.weight),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.workouts});

  final List<WorkoutLog> workouts;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: "History",
      subtitle: "Tap to open · swipe left to delete",
      child: Column(
        children: [
          for (final log in workouts)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Dismissible(
                key: ValueKey(log.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => deleteWorkoutWithUndo(context, log),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.only(right: 20.w),
                  decoration: BoxDecoration(
                    color: const Color(0xffE5383B),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                child: WorkoutLogTile(
                  log: log,
                  onTap: () => openExerciseDonePage(context, log),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
