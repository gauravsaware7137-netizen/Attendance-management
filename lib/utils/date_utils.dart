import 'package:intl/intl.dart';

/// Centralized Date and Time formatting utilities.
/// Reusing DateFormat instances prevents heavy GC churn and CPU overhead in build cycles.
class AppDateUtils {
  AppDateUtils._();

  // Static constant month names to avoid array allocations on every call
  static const List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  // Pre-compiled formatters for complex patterns
  static final DateFormat _fullDateHeader = DateFormat('EEEE, d MMMM yyyy');
  static final DateFormat _dayMonthYear = DateFormat('d MMM yyyy');
  static final DateFormat _dayMonthYearFull = DateFormat('EEEE, MMMM d, yyyy');
  static final DateFormat _time12 = DateFormat('hh:mm a');
  static final DateFormat _timeWithSeconds = DateFormat('hh:mm:ss a');
  static final DateFormat _monthYearLong = DateFormat('MMMM yyyy');
  static final DateFormat _monthYearShort = DateFormat('MMM yyyy');
  static final DateFormat _dayOfWeekSingle = DateFormat('E');
  static final DateFormat _dayMonthShort = DateFormat('d MMM');
  static final DateFormat _receiptDate = DateFormat('dd MMM yyyy');

  /// High-performance zero-regex 'YYYY-MM-DD' date key generator.
  /// ~10x faster than DateFormat.format() by bypassing locale symbol engines.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Formats date to 'EEEE, d MMMM yyyy' (e.g., 'Tuesday, 17 November 2026')
  static String formatFullDateHeader(DateTime date) => _fullDateHeader.format(date);

  /// Formats date to 'EEEE, MMMM d, yyyy'
  static String formatDayMonthYearFull(DateTime date) => _dayMonthYearFull.format(date);

  /// Formats date to 'd MMM yyyy' (e.g., '17 Nov 2026')
  static String formatDayMonthYear(DateTime date) => _dayMonthYear.format(date);

  /// Formats date to 'dd MMM yyyy'
  static String formatReceiptDate(DateTime date) => _receiptDate.format(date);

  /// Formats time to 'hh:mm a' (e.g., '09:30 AM')
  static String formatTime12(DateTime date) => _time12.format(date);

  /// Formats live time to 'hh:mm:ss a' (e.g., '09:30:45 AM')
  static String formatTimeWithSeconds(DateTime date) => _timeWithSeconds.format(date);

  /// Formats nullable time or returns '--:--'
  static String formatTimeOrFallback(DateTime? date, [String fallback = '--:--']) =>
      date != null ? _time12.format(date) : fallback;

  /// Formats to 'MMMM yyyy' (e.g., 'November 2026')
  static String formatMonthYearLong(DateTime date) => _monthYearLong.format(date);

  /// Formats to 'MMM yyyy' (e.g., 'Nov 2026')
  static String formatMonthYearShort(DateTime date) => _monthYearShort.format(date);

  /// Formats to 'd MMM' (e.g., '17 Nov')
  static String formatDayMonthShort(DateTime date) => _dayMonthShort.format(date);

  /// Returns single letter day of week (e.g., 'M', 'T', 'W')
  static String formatSingleDayLetter(DateTime date) {
    final str = _dayOfWeekSingle.format(date);
    return str.isNotEmpty ? str[0] : '';
  }

  /// High-performance 'yyyy-MM' (e.g., '2026-11') generator.
  static String formatPayrollMonth(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  /// Alias for formatPayrollMonth (e.g., '2026-11')
  static String formatYearMonthKey(DateTime date) => formatPayrollMonth(date);

  /// Fast calendar day equality check without string allocations
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns full month name (e.g. 'November' for month 11) using static const list
  static String getMonthName(int month) {
    if (month >= 1 && month <= 12) {
      return _monthNames[month - 1];
    }
    return '';
  }

  /// Normalize date to midnight YYYY-MM-DD
  static DateTime normalizeDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
