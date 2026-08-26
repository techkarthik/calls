import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class PriorityBadge extends StatelessWidget {
  final String priority;
  final bool isCompact;

  const PriorityBadge({
    super.key,
    required this.priority,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color color;
    Color bgColor;
    IconData icon;

    switch (priority.toLowerCase()) {
      case 'high':
        color = AppColors.priorityHigh;
        bgColor = isDark ? AppColors.priorityHighDarkBg : AppColors.priorityHighBg;
        icon = Icons.priority_high_rounded;
        break;
      case 'low':
        color = AppColors.priorityLow;
        bgColor = isDark ? AppColors.priorityLowDarkBg : AppColors.priorityLowBg;
        icon = Icons.arrow_downward_rounded;
        break;
      case 'medium':
      default:
        color = AppColors.priorityMedium;
        bgColor = isDark ? AppColors.priorityMediumDarkBg : AppColors.priorityMediumBg;
        icon = Icons.remove_rounded;
        break;
    }

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.4), width: 0.8),
        ),
        child: Text(
          priority.toUpperCase(),
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            priority,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
