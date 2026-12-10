import 'package:flutter/material.dart';

abstract final class AppTypography {
  static const body = TextStyle(
    fontFamily: 'Geist',
    fontFamilyFallback: ['Arial', 'Roboto'],
  );
  static const display = TextStyle(
    fontFamily: 'Instrument Serif',
    fontFamilyFallback: ['Georgia', 'Times New Roman'],
    height: .98,
  );
  static const label = TextStyle(
    fontSize: 11,
    letterSpacing: 1.65,
    fontWeight: FontWeight.w500,
  );
}
