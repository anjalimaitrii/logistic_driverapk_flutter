import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logistic_driverapk_flutter/theme/app_colors.dart';

/// The web panel's type: Sora for headings, DM Sans for everything else, and
/// small bold letter-spaced uppercase labels.
class AppText {
  AppText._();

  static TextStyle display({double size = 18, FontWeight weight = FontWeight.w700, Color color = AppColors.slate900}) =>
      GoogleFonts.sora(fontSize: size, fontWeight: weight, color: color, letterSpacing: -0.2);

  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.slate900,
    double? height,
  }) =>
      GoogleFonts.dmSans(fontSize: size, fontWeight: weight, color: color, height: height);

  /// Pass the text already upper-cased.
  static TextStyle label({double size = 10, Color color = AppColors.slate400, double spacing = 1.6}) =>
      GoogleFonts.dmSans(fontSize: size, fontWeight: FontWeight.w700, color: color, letterSpacing: spacing);
}
