import 'package:intl/intl.dart';

class DateFormatter {
  /// WhatsApp-style chat list time:
  /// - Today: '10:45 AM'
  /// - Yesterday: 'Yesterday'
  /// - Within this week: 'Monday', 'Tuesday', etc.
  /// - Older: '26/08/2026'
  static String formatWhatsAppTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final localTime = dateTime.toLocal();

    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(localTime.year, localTime.month, localTime.day);

    final differenceInDays = today.difference(messageDate).inDays;

    if (differenceInDays == 0) {
      return DateFormat('h:mm a').format(localTime);
    } else if (differenceInDays == 1) {
      return 'Yesterday';
    } else if (differenceInDays < 7 && differenceInDays > 0) {
      return DateFormat('EEEE').format(localTime);
    } else {
      return DateFormat('dd/MM/yyyy').format(localTime);
    }
  }

  /// Full timestamp formatting for message bubbles: '10:45 AM'
  static String formatBubbleTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return DateFormat('h:mm a').format(dateTime.toLocal());
  }

  /// Full formatted date & time for call details: 'Aug 26, 2026 • 10:45 AM'
  static String formatFullDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    return DateFormat('MMM d, yyyy • h:mm a').format(dateTime.toLocal());
  }

  /// Formats date for section headers: 'Today', 'Yesterday', or 'Aug 26, 2026'
  static String formatDateHeader(DateTime? dateTime) {
    if (dateTime == null) return '';
    final now = DateTime.now();
    final localTime = dateTime.toLocal();

    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(localTime.year, localTime.month, localTime.day);

    final differenceInDays = today.difference(messageDate).inDays;

    if (differenceInDays == 0) {
      return 'Today';
    } else if (differenceInDays == 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMMM d, yyyy').format(localTime);
    }
  }
}
