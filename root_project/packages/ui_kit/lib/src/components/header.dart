import 'package:flutter/material.dart';
import '../icons.dart';
import '../theme.dart';

/// Заголовок экрана с кнопкой назад
/// 
/// Пример: 
/// ```dart
/// AppHeader(title: 'Новости', onBack: Navigatpr.pop)
/// ```
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;
  final PreferredSizeWidget? bottom;

  const AppHeader({super.key, required this.title, this.onBack, this.bottom});

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: onBack != null ? 
        IconButton(onPressed: onBack, icon: const Icon(AppIcons.back, color: Colors.black,)) : null,
      title: Text(title, style: AppTheme.h1,),
      centerTitle: true,
      bottom: bottom,
    );
  }

  @override
    Size get preferredSize {
    final baseHeight = kToolbarHeight;
    final bottomHeight = bottom?.preferredSize.height ?? 0;
    return Size.fromHeight(baseHeight + bottomHeight);
  }
}