import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/call_update_model.dart';
import 'attachment_viewer.dart';

class ChatBubble extends StatelessWidget {
  final CallUpdateModel update;
  final bool isMe;

  const ChatBubble({
    super.key,
    required this.update,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check if this is a system status change banner
    if (update.statusChange != null &&
        update.statusChange!.isNotEmpty &&
        update.message.startsWith('Status changed to')) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard.withOpacity(0.9) : const Color(0xFFE1F5FE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFFB3E5FC),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sync_alt_rounded, size: 14, color: AppColors.secondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  '${update.senderUsername}: ${update.message}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.darkTextPrimary : const Color(0xFF0277BD),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                DateFormatter.formatBubbleTime(update.createdAt),
                style: TextStyle(
                  fontSize: 10,
                  color: isDark ? AppColors.darkTextSecondary : const Color(0xFF546E7A),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Standard WhatsApp chat bubble
    final bubbleColor = isMe
        ? (isDark ? AppColors.darkBubble : AppColors.lightBubble)
        : (isDark ? AppColors.darkIncomingBubble : AppColors.lightIncomingBubble);

    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          top: 4,
          bottom: 4,
          left: isMe ? 48 : 8,
          right: isMe ? 8 : 48,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
            bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Sender Name (if incoming)
            if (!isMe) ...[
              Text(
                update.senderUsername,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 2),
            ],

            // Status tag if attached
            if (update.statusChange != null && update.statusChange!.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 6, top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  update.statusChange!,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],

            // Message text
            Text(
              update.message,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: textColor,
              ),
            ),

            // Attachments
            if (update.attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              AttachmentViewer(attachments: update.attachments),
            ],

            const SizedBox(height: 4),

            // Timestamp and checkmarks
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Spacer(),
                Text(
                  DateFormatter.formatBubbleTime(update.createdAt),
                  style: TextStyle(
                    fontSize: 10,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.done_all_rounded,
                    size: 14,
                    color: AppColors.checkmarkBlue,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
