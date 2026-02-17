import 'package:flutter/material.dart';

/// Основная тема приложения (цвета, текстовые стили, радиусы и отступы)
class AppTheme {
  AppTheme._();

  /// Основные цвета
  static const Color primary = Color(0xFF4B9EFF);
  static const Color secondary = Color(0xFFEDF3FF);
  static const Color error = Color(0xFFFF4D4D);
  static const Color success = Color(0xFF32C671);
  static const Color textPrimary = Color(0xFF1C1C1C);
  static const Color textSecondary = Color(0xFF7A7A7A);
  static const Color backgroundColor = Colors.white;

  /// Общие отступы
  static const double padding = 16.0;
  static const double radius = 12.0;

  /// Текстовые стили
  static const TextStyle h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: textPrimary
  );

  static const TextStyle body = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: textPrimary
  );

  static const TextStyle hint = TextStyle(
    fontSize: 14,
    color: textSecondary
  );
}