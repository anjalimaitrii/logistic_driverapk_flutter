import 'package:flutter/material.dart';

/// "Shift Log" palette — warm asphalt dark + a single GPS-teal accent.
/// Deliberately not a stock dark-navy dashboard: charcoal reads as
/// "road at night", paper reads as "work-order card", teal is the one
/// accent spent on anything the driver needs to notice or act on.
class AppColors {
  AppColors._();

  static const asphalt = Color(0xFF14110F);
  static const asphaltPanel = Color(0xFF241F1B);
  static const paper = Color(0xFFFBF7F0);
  static const teal = Color(0xFF22E6C9);
  static const tealDeep = Color(0xFF0E8F82);
  static const warn = Color(0xFFE0526B);
}
