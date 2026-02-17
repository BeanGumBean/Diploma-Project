import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import '../app_roter.dart';
import 'dart:io';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();

  String? _emailError;
  String? _passError;

  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();

  bool _visPass = true;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      setState(() {
        if (!_emailFocus.hasFocus) _validateEmail();
      });
    });

    _passFocus.addListener(() {
      setState(() {
        if (!_passFocus.hasFocus) _validPassword();
      });
    });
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

  void _validPassword() {
    final value = _passCtl.text.trim();

    if (value.isEmpty) {
      _passError = 'Введите пароль';
      return;
    }

    if (value.length < 6) {
      _passError = 'Пароль должен содержать миниму 6 символов';
      return;
    }

    _passError = null;
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _checkInter() async {
    try {
      await InternetAddress.lookup('google.com');
      return false;
    }
    catch (e) {
      if (mounted) {
        _showMessage('Нет подключения к интернету');
      }
      return true;
    }
  }

  Future _login() async { 
    final inter = await _checkInter();
    if (inter) {
      return;
    }

    setState(() {
      _validateEmail();
      _validPassword();
    });

    if (_emailError != null || _passError != null) {
      return;
    }

    setState(() => _isLoading = true);  
    for (int i = 0; i <= 2; i++) {
      try {
        await Supabase.instance.client.auth.signInWithPassword(email: _emailCtl.text.trim(), password: _passCtl.text.trim());
        setState(() => _isLoading = false); 
        Navigator.pushNamedAndRemoveUntil(context, AppRouter.products, (route) => false);
        return;
      }
      on AuthException catch(e) {
        if (mounted) {
          switch (e.message) {
            case 'Invalid login credentials':
              _showMessage('Неверный логин или пароль');
              setState(() => _isLoading = false);
              return;
            case 'Email not confirmed':
              _showMessage('Подтвердите Email');
              setState(() => _isLoading = false);
              return;
            default:
              debugPrint('Неизвестная ошибка авторизации, попытка(${i.toString()}): ${e.message}');
          }
        }
      }
      catch(e) {
        debugPrint('Ошибка авторизации, попытка(${i.toString()}): ${e.toString()}');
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
        child: Center(
          child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height:24),
              Text('Вход', style: AppTheme.h1),
              SizedBox(height:24),
              InputField(label: 'Email', controller: _emailCtl, errorText: _emailError, focusNode: _emailFocus, state: _emailError != null ? InputState.error : InputState.normal),
              SizedBox(height:24),
              InputField(label: 'Пароль', controller: _passCtl, obscure: _visPass, errorText: _passError, focusNode: _passFocus, state: _passError != null ? InputState.error : InputState.normal, suffix: IconButton(onPressed: () {setState(() {_visPass = !_visPass;});}, icon: Icon(_visPass ? Icons.visibility_off : Icons.visibility))),
              SizedBox(height:24),
              PrimaryButton(text: _isLoading ? '...' : 'Войти', onPressed: _isLoading ? null : _login),
              SizedBox(height:24),
              SecondaryButton(text: 'Зарегистрироваться', onPressed: () => Navigator.pushNamed(context, AppRouter.register)),
              SizedBox(height:24),
              SecondaryButton(text: 'Забыли пароль?', onPressed: () => Navigator.pushNamed(context, AppRouter.forgot)),
            ],
          ))),)),
    );
  }

  @override
  void dispose() {
    _passFocus.dispose();
    _emailFocus.dispose();
    _passCtl.dispose();
    _emailCtl.dispose();
    super.dispose();
  }
}