import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/file_helper.dart';
import '../../models/attachment_model.dart';

class AttachmentViewer extends StatelessWidget {
  final List<AttachmentModel> attachments;
  final Function(AttachmentModel)? onRemove;
  final bool isEditable;

  const AttachmentViewer({
    super.key,
    required this.attachments,
    this.onRemove,
    this.isEditable = false,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: attachments.map((att) {
        final icon = FileHelper.getFileIcon(att.fileName);
        final color = FileHelper.getFileColor(att.fileName);
        final sizeStr = FileHelper.formatFileSize(att.fileSize);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : const Color(0xFFF0F2F5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      att.fileName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (att.fileSize > 0)
                      Text(
                        sizeStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (isEditable && onRemove != null) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => onRemove!(att),
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(2.0),
                    child: Icon(Icons.close_rounded, size: 16, color: Colors.grey),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }
}
