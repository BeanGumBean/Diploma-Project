import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_roter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final _emailCtl = TextEditingController();
  final _passCtl = TextEditingController();

  bool _visPass = true;

  String? _emailError;
  String? _passError;

  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();

  bool _agree = false;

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

  void _showPriv() {
    showDialog(context: context, builder: (_) => AlertDialog(title: Text('Условия политики конфиденциальности', style: AppTheme.h1), content: Text('Принимая данные пункты, вы даёте своё согласие на хранение вашего Email в нашей базе данных, а также на определние вашего местоположения по вашему желанию.', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],));
  }

  Future _registr() async {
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

    if (_agree == false) {
      showDialog(context: context, builder: (_) => AlertDialog(title: Text('Ошибка регистрации', style: AppTheme.h1), content: Text('Необходимо принять условия', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],));
      return;
    }

    setState(() => _isLoading = true);
    for (int i = 0; i <= 2; i++) {
      try {
        await Supabase.instance.client.auth.signUp(email: _emailCtl.text.trim(), password: _passCtl.text.trim());
        await Supabase.instance.client.from('profile').insert({'email': _emailCtl.text.trim()});
        setState(() => _isLoading = false);
        await showDialog(context: context, builder: (_) => AlertDialog(title: Text('Аккаунт успешно зарегистрирован', style: AppTheme.h1), content: Text('Сообщение для подтверждения email было отправлено', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],));
        Navigator.pushNamedAndRemoveUntil(context, AppRouter.login, (route) => false);
        return;
      }
      catch(e) {
        debugPrint('Ошибка регистрации, попытка(${i.toString()}): ${e.toString()}');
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
              SizedBox(height: 24,),
              Text('Регистрация', style: AppTheme.h1),
              SizedBox(height: 24,),
              InputField(label: 'Email', controller: _emailCtl, errorText: _emailError, focusNode: _emailFocus, state: _emailError != null ? InputState.error : InputState.normal),
              SizedBox(height: 24,),
              InputField(label: 'Пароль', controller: _passCtl, obscure: _visPass, errorText: _passError, focusNode: _passFocus, state: _passError != null ? InputState.error : InputState.normal, suffix: IconButton(onPressed: () {setState(() {_visPass = !_visPass;});}, icon: Icon(_visPass ? Icons.visibility_off : Icons.visibility))),
              SizedBox(height: 24,),
              Row(children: [
                Checkbox(value: _agree, onChanged: (v) => setState(() => _agree = v!)),
                Expanded(child: GestureDetector(onTap: () => _showPriv(), child: Text('Согласен с политикой конфиденциальности'),))
              ],),
              SizedBox(height: 24,),
              PrimaryButton(onPressed: _isLoading ? null : _registr, text: _isLoading ? '...' : 'Зарегистрироваться'),
              SizedBox(height: 24,),
              SecondaryButton(onPressed: () => Navigator.pushNamed(context, AppRouter.login), text: 'У вас уже есть аккаунт?')
            ],
          ),
        )),)),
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