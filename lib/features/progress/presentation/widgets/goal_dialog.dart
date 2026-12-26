import 'package:flutter/material.dart';

import 'package:gym/core/theme/app_colors.dart';

/// Lets the user pick how many workout days per week they aim for.
Future<int?> showWeeklyGoalDialog(BuildContext context, int current) {
  var goal = current.clamp(1, 7);
  return showDialog<int>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Weekly goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('How many days a week do you want to train?'),
            const SizedBox(height: 18),
            TweenAnimationBuilder<double>(
              tween: Tween(end: goal.toDouble()),
              duration: const Duration(milliseconds: 250),
              builder: (context, v, _) => Text(
                '${v.round()} day${v.round() == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
            Slider(
              value: goal.toDouble(),
              min: 1,
              max: 7,
              divisions: 6,
              activeColor: AppColors.primary,
              label: '$goal',
              onChanged: (v) => setState(() => goal = v.round()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, goal),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}
