import 'package:flutter/material.dart';
import 'package:gym/core/theme/app_colors.dart';
import 'package:gym/core/widgets/pressable.dart';
import 'package:gym/features/membership/presentation/pages/membership_details_page.dart';

import '../../domain/entities/membership_plan.dart';

class MembershipCard extends StatelessWidget {
  final MembershipPlan plan;
  final bool highlighted;

  const MembershipCard({
    super.key,
    required this.plan,
    this.highlighted = false,
  });

  void _open(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MembershipDetailsPage(plan: plan)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final perMonth =
        plan.duration > 0 ? (plan.price / plan.duration * 30).round() : null;
    final fg = highlighted ? Colors.white : AppColors.textDark;
    final muted = highlighted ? Colors.white70 : AppColors.textMuted;

    return Pressable(
      scale: 0.98,
      onTap: () => _open(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: highlighted ? null : Colors.white,
          gradient: highlighted ? AppColors.primaryGradient : null,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(
                alpha: highlighted ? 0.35 : 0.08,
              ),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Hero(
                    tag: 'plan-${plan.id}',
                    child: Material(
                      color: Colors.transparent,
                      child: Text(
                        plan.name,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: fg,
                        ),
                      ),
                    ),
                  ),
                ),
                if (highlighted)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "MOST POPULAR",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "₹${plan.price}",
                  style: TextStyle(
                    fontSize: 30,
                    color: highlighted ? Colors.white : AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6, bottom: 5),
                  child: Text(
                    "/ ${plan.duration} days",
                    style: TextStyle(color: muted),
                  ),
                ),
              ],
            ),
            if (perMonth != null && plan.duration > 31)
              Text(
                "≈ ₹$perMonth per month",
                style: TextStyle(color: muted, fontSize: 12),
              ),
            const SizedBox(height: 12),
            Divider(color: highlighted ? Colors.white30 : null),
            ...plan.features.take(4).map(
                  (feature) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: highlighted ? Colors.white : Colors.green,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(feature, style: TextStyle(color: fg)),
                        ),
                      ],
                    ),
                  ),
                ),
            if (plan.features.length > 4)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  "+${plan.features.length - 4} more",
                  style: TextStyle(color: muted),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => _open(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      highlighted ? Colors.white : AppColors.primary,
                  foregroundColor:
                      highlighted ? AppColors.primary : Colors.white,
                ),
                child: const Text(
                  "Choose Plan",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
