import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';

/// Состояния поля ввода
enum InputState {normal, error, disabled, focused}

/// Универсальное поле ввода в приложении
///
/// Отображает ошибку, подсказку, поддерживает все состояния.
/// Пример: 
/// ```dart
/// InputField(
///  label: 'Email',
///  hint: 'Введите почту',
///  state: InputState.error,
///  errorText: 'Неверный формат'
/// )
/// ```
class InputField extends StatelessWidget {
  final String label;
  final String? hint;
  final String? errorText;
  final InputState state;
  final TextEditingController? controller;
  final bool obscure;
  final Widget? suffix;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? textInputFormatters;
  final void Function(String)? onSumbit;

  const InputField({
    super.key,
    required this.label,
    this.hint,
    this.errorText,
    this.state = InputState.normal,
    this.controller,
    this.obscure = false,
    this.suffix,
    this.focusNode,
    this.textInputFormatters,
    this.onSumbit
  });

  Color get _borderColor {
    switch(state) {
      case InputState.error:
        return AppTheme.error;
      case InputState.disabled:
        return Colors.grey.shade300;
      case InputState.focused:
        return AppTheme.primary;
      default:
        return Colors.grey.shade400;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.body),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          enabled: state != InputState.disabled,
          focusNode: focusNode,
          onSubmitted: onSumbit,
          inputFormatters: textInputFormatters,
          decoration: InputDecoration(
            suffixIcon: suffix,
            hintText: hint,
            hintStyle: AppTheme.hint,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide: BorderSide(color: _borderColor)
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              borderSide: BorderSide(color: AppTheme.primary, width: 2)
            )
          ),
        ),
        if (state == InputState.error && errorText != null)
          Padding(padding: const EdgeInsets.only(top: 4),
            child: Text(errorText!, style: TextStyle(color: AppTheme.error),),
          ) 
      ],
    );
  }
}