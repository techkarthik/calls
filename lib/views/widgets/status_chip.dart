import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final bool isSelected;
  final VoidCallback? onTap;

  const StatusChip({
    super.key,
    required this.status,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'completed':
        color = AppColors.statusCompleted;
        icon = Icons.check_circle_rounded;
        break;
      case 'need more info':
        color = AppColors.statusNeedMoreInfo;
        icon = Icons.info_rounded;
        break;
      case 'cancelled':
        color = AppColors.statusCancelled;
        icon = Icons.cancel_rounded;
        break;
      case 'pending':
      default:
        color = AppColors.statusPending;
        icon = Icons.hourglass_top_rounded;
        break;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isSelected
        ? color
        : isDark
            ? color.withOpacity(0.18)
            : color.withOpacity(0.12);

    final textColor = isSelected ? Colors.white : color;

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? color : color.withOpacity(0.4),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      );
    }

    return content;
  }
}
