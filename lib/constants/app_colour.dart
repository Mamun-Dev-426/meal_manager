import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0C0E12);
  static const Color card = Color(0xFF151A21);
  static const Color cardLight = Color(0xFF1C222C);
  static const Color input = Color(0xFF1F2633);

  static const Color primary = Color(0xFF52FB17);
  static const Color primaryDark = Color(0xFF36B80D);

  static const Color white = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA6A8AD);
  static const Color border = Color(0xFF232D38);
  static const Color error = Color(0xFFFF5252);

  // Premium Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF52FB17), Color(0xFF34C80B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF181D26), Color(0xFF12161E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
