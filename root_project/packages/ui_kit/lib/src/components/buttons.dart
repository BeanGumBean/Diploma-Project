import 'package:flutter/material.dart';
import '../theme.dart';

/// Базовая кнопка приложения
/// 
/// Все кнопки используют этот класс как основу.
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.color = AppTheme.primary,
    this.textColor = Colors.white
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: Colors.grey.shade300,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24)
      ),
      child: Text(text, style: TextStyle(color: textColor),));
  }
}

/// Основная кнопка
class PrimaryButton extends AppButton {
  const PrimaryButton({super.key, required super.text, super.onPressed});
}

/// Вторичная кнопка
class SecondaryButton extends AppButton {
  const SecondaryButton({super.key, required super.text, super.onPressed}) : super(color: AppTheme.secondary, textColor: AppTheme.textPrimary);
}