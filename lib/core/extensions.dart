// lib/core/extensions.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// String Extensions
extension StringExtensions on String {
  /// Capitalize first letter of each word
  String get titleCase {
    if (isEmpty) return this;
    return split(' ')
        .map((word) => word.isNotEmpty
            ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
            : '')
        .join(' ');
  }

  /// Remove "kg" and return integer
  int get kgToInt {
    return int.tryParse(replaceAll('kg', '').trim()) ?? 0;
  }

  /// Check if string is a valid phone number (Oman format)
  bool get isValidOmanPhone {
    final cleaned = replaceAll(RegExp(r'\D'), '');
    return cleaned.length == 8 && cleaned.startsWith(RegExp(r'[7-9]'));
  }

  /// Convert to double (for lat/lng)
  double get toDoubleSafe => double.tryParse(this) ?? 0.0;
}

/// Nullable String Extensions
extension NullableStringExtensions on String? {
  /// Safe null check + empty check
  bool get isNullOrEmpty => this == null || this!.isEmpty;

  /// Return this if not null/empty, otherwise fallback
  String orDefault(String fallback) => isNullOrEmpty ? fallback : this!;
}

/// Double Extensions
extension DoubleExtensions on double {
  /// Format with 2 decimals only if needed
  String get clean => toStringAsFixed(this % 1 == 0 ? 0 : 2);

  /// Convert meters to kilometers
  String get metersToKm => (this / 1000).clean;
}

/// Num Extensions (works for int & double)
extension NumExtensions on num {
  /// Add space as thousand separator
  String get withSeparator {
    final formatter = NumberFormat('#,##0', 'en_US');
    return formatter.format(this);
  }
}

/// DateTime Extensions
extension DateTimeExtensions on DateTime {
  /// Format as "Tue, 25 Mar 2025"
  String get formatted => DateFormat('EEE, dd MMM yyyy').format(this);

  /// Format as "25 Mar"
  String get short => DateFormat('dd MMM').format(this);

  /// Check if same day
  bool isSameDay(DateTime other) {
    return year == other.year && month == other.month && day == other.day;
  }
}

/// BuildContext Extensions
extension BuildContextExtensions on BuildContext {
  /// Easy access to theme
  ThemeData get theme => Theme.of(this);

  /// Easy access to text theme
  TextTheme get textTheme => theme.textTheme;

  /// Easy access to primary color
  Color get primaryColor => theme.primaryColor;

  /// Show snackbar easily
  void showSnackBar(String message, {bool error = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Hide keyboard
  void unfocus() => FocusScope.of(this).unfocus();
}

/// List Extensions
extension ListExtensions<T> on List<T> {
  /// Safe access with fallback
  T? get safeGet => isNotEmpty ? this[0] : null;

  /// Split list into chunks
  List<List<T>> chunk(int size) {
    return [for (int i = 0; i < length; i += size) sublist(i, i + size > length ? length : i + size)];
  }
}

/// Widget Extensions
extension WidgetExtensions on Widget {
  /// Add padding
  Widget padAll(double padding) => Padding(padding: EdgeInsets.all(padding), child: this);

  /// Add symmetric padding
  Widget padSym({double h = 0, double v = 0}) =>
      Padding(padding: EdgeInsets.symmetric(horizontal: h, vertical: v), child: this);

  /// Center widget
  Widget get centered => Center(child: this);

  /// Wrap with Card
  Widget get carded => Card(child: this);

  /// Add tap gesture
  Widget onTap(VoidCallback onTap) => GestureDetector(onTap: onTap, child: this);
}