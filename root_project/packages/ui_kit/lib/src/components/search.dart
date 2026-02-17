import 'package:flutter/material.dart';
import '../icons.dart';
import '../theme.dart';

/// Поисковая строка
/// 
/// Пример: 
/// ```dart
/// SearchField(onChanged: print)
/// ```
class SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  final String hint;
  final TextEditingController? controller;

  const SearchField({super.key, required this.onChanged, this.hint = 'Поиск...', this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(AppIcons.search),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius)
        )
      ),
    );
  }
}