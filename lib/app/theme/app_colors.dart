import 'package:flutter/material.dart';

abstract final class AppColors {
  // Primary Green Palette (Rafiq Brand)
  static const Color primary = Color(0xFF16A34A);
  static const Color primaryDark = Color(0xFF15803D);
  static const Color primaryDeep = Color(0xFF166534);
  static const Color primaryLight = Color(0xFF22C55E);
  static const Color primarySoft = Color(0xFFDCFCE7);
  static const Color primarySurface = Color(0xFFF0FDF4);

  // Neutrals
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFEDF2F7);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textHint = Color(0xFF94A3B8);

  // Chat Bubbles
  static const Color outgoingBubble = Color(0xFF16A34A);
  static const Color outgoingBubbleSending = Color(0xFF4ADE80);
  static const Color incomingBubble = Color(0xFFFFFFFF);
  static const Color chatCanvas = Color(0xFFF3F6F4);

  // Status
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
}
