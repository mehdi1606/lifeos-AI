import 'package:intl/intl.dart';

class DateFormatter {
  // Standard date formats
  static final DateFormat _dateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('MMM dd, yyyy hh:mm a');
  static final DateFormat _shortDateFormat = DateFormat('MMM dd');
  static final DateFormat _dayMonthFormat = DateFormat('dd MMM');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat _weekdayFormat = DateFormat('EEEE');
  static final DateFormat _shortWeekdayFormat = DateFormat('EEE');
  static final DateFormat _fullDateFormat = DateFormat('EEEE, MMMM dd, yyyy');
  static final DateFormat _isoFormat = DateFormat('yyyy-MM-dd');

  // Format date
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }

  // Format time
  static String formatTime(DateTime dateTime) {
    return _timeFormat.format(dateTime);
  }

  // Format date and time
  static String formatDateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime);
  }

  // Format short date (Jan 15)
  static String formatShortDate(DateTime date) {
    return _shortDateFormat.format(date);
  }

  // Format day and month (15 Jan)
  static String formatDayMonth(DateTime date) {
    return _dayMonthFormat.format(date);
  }

  // Format month and year (January 2024)
  static String formatMonthYear(DateTime date) {
    return _monthYearFormat.format(date);
  }

  // Format weekday (Monday)
  static String formatWeekday(DateTime date) {
    return _weekdayFormat.format(date);
  }

  // Format short weekday (Mon)
  static String formatShortWeekday(DateTime date) {
    return _shortWeekdayFormat.format(date);
  }

  // Format full date (Monday, January 15, 2024)
  static String formatFullDate(DateTime date) {
    return _fullDateFormat.format(date);
  }

  // Format ISO date (2024-01-15)
  static String formatIsoDate(DateTime date) {
    return _isoFormat.format(date);
  }

  // Get smart date string (Today, Tomorrow, Yesterday, or date)
  static String getSmartDateString(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);

    final difference = dateOnly.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference == -1) {
      return 'Yesterday';
    } else if (difference > 1 && difference < 7) {
      return _weekdayFormat.format(date);
    } else {
      return _shortDateFormat.format(date);
    }
  }

  // Get smart date time string
  static String getSmartDateTimeString(DateTime dateTime) {
    final smartDate = getSmartDateString(dateTime);
    final time = formatTime(dateTime);

    if (smartDate == 'Today' || smartDate == 'Tomorrow' || smartDate == 'Yesterday') {
      return '$smartDate at $time';
    }

    return '${formatShortDate(dateTime)} at $time';
  }

  // Check if date is today
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  // Check if date is tomorrow
  static bool isTomorrow(DateTime date) {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day;
  }

  // Check if date is yesterday
  static bool isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
  }

  // Check if date is this week
  static bool isThisWeek(DateTime date) {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return date.isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
        date.isBefore(endOfWeek.add(const Duration(days: 1)));
  }

  // Get start of day
  static DateTime startOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // Get end of day
  static DateTime endOfDay(DateTime date) {
    return DateTime(date.year, date.month, date.day, 23, 59, 59);
  }

  // Get start of week (Monday)
  static DateTime startOfWeek(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  // Get end of week (Sunday)
  static DateTime endOfWeek(DateTime date) {
    return date.add(Duration(days: 7 - date.weekday));
  }

  // Get start of month
  static DateTime startOfMonth(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  // Get end of month
  static DateTime endOfMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0);
  }

  // Get days in month
  static int daysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  // Format duration
  static String formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}d ${duration.inHours.remainder(24)}h';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  // Get date range string
  static String getDateRangeString(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month) {
      return '${start.day} - ${formatShortDate(end)}';
    } else if (start.year == end.year) {
      return '${formatDayMonth(start)} - ${formatShortDate(end)}';
    } else {
      return '${formatShortDate(start)} - ${formatShortDate(end)}';
    }
  }
}
