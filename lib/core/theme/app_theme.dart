import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

final _base = ThemeData.dark(useMaterial3: true);

OutlineInputBorder _outline(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(8),
  borderSide: BorderSide(color: color),
);

final appTheme = _base.copyWith(
  scaffoldBackgroundColor: AppColors.background,
  colorScheme: _base.colorScheme.copyWith(
    primary: AppColors.accent,
    onPrimary: AppColors.background,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.border,
  ),
  textTheme: _base.textTheme.apply(
    fontFamily: AppTypography.body.fontFamily,
    fontFamilyFallback: AppTypography.body.fontFamilyFallback,
    bodyColor: AppColors.text,
    displayColor: AppColors.text,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.background.withValues(alpha: .6),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
    border: _outline(AppColors.border),
    enabledBorder: _outline(AppColors.border),
    focusedBorder: _outline(AppColors.accent),
    disabledBorder: _outline(AppColors.border),
    hintStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  ),
);
