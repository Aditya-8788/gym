import 'package:flutter/material.dart';

import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/utils/date_utils.dart';

/// GitHub-style grid of the last 12 weeks. Each column is a week
/// (Mon→Sun top to bottom); darker = more exercises logged that day.
/// Tap a square to see the date and count.
class ActivityHeatmap extends StatefulWidget {
  const ActivityHeatmap({super.key, required this.activity, DateTime? today})
      : _today = today;

  /// Exercises per day, oldest first; last element is today.
  final List<int> activity;
  final DateTime? _today;

  @override
  State<ActivityHeatmap> createState() => _ActivityHeatmapState();
}

class _ActivityHeatmapState extends State<ActivityHeatmap> {
  int? _selected;

  Color _colorFor(int count) {
    if (count <= 0) return AppColors.grid;
    if (count == 1) return AppColors.primary.withValues(alpha: 0.35);
    if (count <= 3) return AppColors.primary.withValues(alpha: 0.6);
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final today = AppDateUtils.dayOnly(widget._today ?? DateTime.now());
    final n = widget.activity.length;
    final firstDay = today.subtract(Duration(days: n - 1));
    // Pad the front so the first column starts on a Monday.
    final lead = firstDay.weekday - 1;
    final cells = lead + n;
    final weeks = (cells / 7).ceil();
    final sel = _selected;
    final selDate = sel == null ? null : firstDay.add(Duration(days: sel));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 4.0;
            const labelWidth = 26.0;
            final size = ((constraints.maxWidth - labelWidth) / weeks - gap)
                .clamp(8.0, 22.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: labelWidth,
                  child: Column(
                    children: [
                      for (var d = 0; d < 7; d++)
                        SizedBox(
                          height: size + gap,
                          child: Text(
                            d.isEven ? AppDateUtils.weekdayShort[d][0] : '',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (var w = 0; w < weeks; w++)
                  Padding(
                    padding: const EdgeInsets.only(right: gap),
                    child: Column(
                      children: [
                        for (var d = 0; d < 7; d++)
                          _cell(w * 7 + d - lead, size, gap, w),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            selDate == null
                ? 'Tap a square to see that day'
                : '${AppDateUtils.friendly(selDate)} · '
                    '${widget.activity[sel!]} exercise'
                    '${widget.activity[sel] == 1 ? '' : 's'}',
            key: ValueKey(sel),
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }

  Widget _cell(int index, double size, double gap, int week) {
    if (index < 0 || index >= widget.activity.length) {
      return SizedBox(width: size, height: size + gap);
    }
    final count = widget.activity[index];
    final selected = index == _selected;
    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: GestureDetector(
        onTap: () => setState(() => _selected = selected ? null : index),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: 300 + week * 45),
          curve: Curves.easeOutBack,
          builder: (context, v, child) =>
              Transform.scale(scale: v, child: child),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _colorFor(count),
              borderRadius: BorderRadius.circular(4),
              border: selected
                  ? Border.all(color: AppColors.textDark, width: 2)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
