import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DateTimeHelper {
  static String formatDateWithDay(DateTime date) {
    return DateFormat('yyyy-MM-dd (EEEE)').format(date);
  }

  static String formatDisplayDate(DateTime date) {
    return DateFormat('EEEE, dd MMM yyyy').format(date);
  }

  static String formatTimeRange(BuildContext context, TimeOfDay start, TimeOfDay end) {
    return '${start.format(context)} - ${end.format(context)}';
  }
}