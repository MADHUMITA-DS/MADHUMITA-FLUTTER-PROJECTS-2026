import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static String currency(double amount) {
    return '₹${amount.toStringAsFixed(0)}';
  }

  static String currencyDecimal(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  static String distance(double km) {
    if (km < 1) {
      return '${(km * 1000).toInt()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  static String date(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String time(DateTime time) {
    return DateFormat('hh:mm a').format(time);
  }

  static String dateTime(DateTime dt) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  static String dayOfWeek(DateTime date) {
    return DateFormat('EEEE').format(date);
  }

  static String shortDate(DateTime date) {
    return DateFormat('dd/MM/yy').format(date);
  }
}
