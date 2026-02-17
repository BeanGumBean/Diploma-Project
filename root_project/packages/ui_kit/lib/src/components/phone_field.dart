import 'package:flutter/material.dart';
import 'input_field.dart';
import 'package:flutter/services.dart';

class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }

    var d = digits;
    if (d.startsWith('8')) {
      d = '7${d.substring(1)}';
    }

    if (d.length > 11) {
      d = d.substring(0, 11);
    }

    final buffer = StringBuffer();

    buffer.write('+7');

    if (d.length >= 2) {
      buffer.write(' (');
      buffer.write(d.substring(1, d.length.clamp(1, 4)));
    }

    if (d.length >= 5) {
      buffer.write(')');
    }

    if (d.length >= 5) {
      buffer.write(' ');
      buffer.write(d.substring(4, d.length.clamp(4, 7)));
    }

    if (d.length >= 8) {
      buffer.write('-');
      buffer.write(d.substring(7, d.length.clamp(7, 9)));
    }

    if (d.length >= 10) {
      buffer.write('-');
      buffer.write(d.substring(9, d.length.clamp(9, 11)));
    }

    final text = buffer.toString();

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}



class PhoneInputField extends StatelessWidget {
  final TextEditingController controller;
  final String? errorText;
  final FocusNode? focusNode;

  const PhoneInputField({
    super.key,
    required this.controller,
    this.errorText,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return InputField(
      label: 'Телефон',
      controller: controller,
      hint: '+7 (___) ___-__-__',
      errorText: errorText,
      focusNode: focusNode,
      state: errorText != null ? InputState.error : InputState.normal,
      textInputFormatters: [PhoneInputFormatter()],
    );
  }
}
