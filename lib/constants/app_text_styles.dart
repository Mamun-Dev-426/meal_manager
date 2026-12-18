
import 'package:flutter/material.dart';
import 'app_colour.dart';

class AppTextStyles {
  static const TextStyle heading = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: AppColors.white,
  );

  static const TextStyle subHeading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.white,
  );

  static const TextStyle secondary = TextStyle(
    fontSize: 12,
    color: AppColors.secondaryText,
  );
}
