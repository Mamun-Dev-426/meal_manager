import 'package:flutter/material.dart';

/// Responsive design utility helper to keep UI consistent across all mobile devices.
class Responsive {
  /// Screen width
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  /// Screen height
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  /// Check if phone screen is small (< 360dp width)
  static bool isSmall(BuildContext context) => width(context) < 360;

  /// Check if device is tablet/large screen (>= 600dp width)
  static bool isTablet(BuildContext context) => width(context) >= 600;

  /// Scaled font size based on standard width (375dp)
  static double sp(BuildContext context, double size) {
    final w = width(context);
    double scale = w / 375.0;
    if (scale < 0.85) scale = 0.85;
    if (scale > 1.15) scale = 1.15;
    return size * scale;
  }

  /// Responsive padding / margin spacing
  static double space(BuildContext context, double padding) {
    final w = width(context);
    double scale = w / 375.0;
    if (scale < 0.85) scale = 0.85;
    if (scale > 1.15) scale = 1.15;
    return padding * scale;
  }

  /// Grid aspect ratio for dashboard cards
  static double dashboardAspectRatio(BuildContext context) {
    final w = width(context);
    if (w < 350) return 0.92;
    if (w < 380) return 1.0;
    if (w < 450) return 1.05;
    if (w >= 600) return 1.3;
    return 1.1;
  }
}
