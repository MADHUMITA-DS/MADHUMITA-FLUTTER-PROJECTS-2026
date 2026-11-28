/// Small helpers that turn numbers and dates into readable text.
/// (The `intl` package is not used, so the formats are written by hand.)
class Format {
  Format._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Example: 12 Sep 2026
  static String date(DateTime value) =>
      '${value.day} ${_months[value.month - 1]} ${value.year}';

  /// Example: 12 Sep 2026, 04:30 PM
  static String dateTime(DateTime value) =>
      '${date(value)}, ${timeOfDay(value)}';

  /// Example: 04:30 PM
  static String timeOfDay(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }

  /// Example: 18.5 kg (always shows one decimal place)
  static String weight(double value) => '${value.toStringAsFixed(1)} kg';

  /// Example: 2.5 kg or 500 g for very small amounts.
  static String weightSmart(double value) {
    if (value < 1) return '${(value * 1000).round()} g';
    return '${value.toStringAsFixed(1)} kg';
  }

  /// Example: 12,500
  static String number(num value) {
    final text = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  /// Example: 68.0 % or 68 % (no decimals when the value is a whole number)
  static String percent(double value) {
    if ((value - value.round()).abs() < 0.05) return '${value.round()}%';
    return '${value.toStringAsFixed(1)}%';
  }

  /// Short relative time used in the notification list.
  static String relativeTime(DateTime value) {
    final difference = DateTime.now().difference(value);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes} min ago';
    if (difference.inDays < 1) return '${difference.inHours} hr ago';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    return date(value);
  }
}
