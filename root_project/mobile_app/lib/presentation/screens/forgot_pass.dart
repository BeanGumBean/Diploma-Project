import 'package:flutter/material.dart';
import 'package:probafluttersam1/presentation/screens/otp_verification.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import '../app_roter.dart';
import 'dart:io';

class ForgotScreen extends StatefulWidget {
  const ForgotScreen({super.key});
  @override
  State<ForgotScreen> createState() => _ForgotScreenstate();
}

class _ForgotScreenstate extends State<ForgotScreen> {
  final _emailCtl = TextEditingController();
  String? _emailError;
  final _emailFocus = FocusNode();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      setState(() {
        if (!_emailFocus.hasFocus) _validateEmail();
      });
    });
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _validateEmail() {
    final value = _emailCtl.text.trim();

    if (value.isEmpty) {
      _emailError = 'Введите email';
      return;
    }

    final reg = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-z]{2,}$');

    if (!reg.hasMatch(value)) {
      _emailError = 'Введите корректный email';
      return;
    }

    _emailError = null;
  }

  Future<bool> _checkInter() async {
    try {
      await InternetAddress.lookup('google.com');
      return false;
    }
    catch (e) {
      _showMessage('Нет подключения к интернету');
      return true;
    }
  }
  
  Future _chahgePass() async {
    final inter = await _checkInter();
    if (inter) {
      return;
    }

    setState(() {
      _validateEmail();
    });

    if (_emailError != null) {
      return;
    }

    setState(() => _isLoading = true);
    for (int i = 0; i <= 2; i++) {
      try {
        final user = await Supabase.instance.client.schema('public').from("profile").select('email').eq('email', _emailCtl.text.trim());
        if (user.isEmpty) {
          showDialog(context: context, builder: (_) => AlertDialog(title: Text('Ошибка', style: AppTheme.h1), content: Text('Такого аккаунта нет, попробуйте созать новый', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],));
          setState(() => _isLoading = false);
          return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => OTPScreen(email: _emailCtl.text.trim())));
        setState(() => _isLoading = false);
        return;
      }
      catch(e) {
        debugPrint('Ошибка восстановления пароля, попытка(${i.toString()}): ${e.toString()}');
        setState(() => _isLoading = false);
      }
    }

    setState(() => _isLoading = false);
    if (mounted) {
      _showMessage('Произошла ошибка, проверьте подключение к Интернету и повторите попытку позже');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(child: Padding(
        padding: const EdgeInsets.all(AppTheme.padding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 24),
            Text('Восстановление пароля', style: AppTheme.h1),
            SizedBox(height: 24,),
            InputField(label: 'Email', controller: _emailCtl, errorText: _emailError, focusNode: _emailFocus, state: _emailError != null ? InputState.error : InputState.normal),
            SizedBox(height: 24,),
            PrimaryButton(text: _isLoading ? '...' : 'Отправить', onPressed: _isLoading ? null : _chahgePass),
            SizedBox(height: 24,),
            SecondaryButton(text: 'Назад', onPressed: () => Navigator.pushNamed(context, AppRouter.login))
          ],
        )))
    );
  }

  @override
  void dispose() {
    _emailFocus.dispose();
    _emailCtl.dispose();
    super.dispose();
  }
}