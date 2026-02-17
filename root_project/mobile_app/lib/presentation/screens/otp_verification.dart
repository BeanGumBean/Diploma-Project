import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:crypto/crypto.dart';
import 'package:ui_kit/ui_kit.dart';
import '../app_roter.dart';
import 'dart:io';

class OTPScreen extends StatefulWidget {
  final String email;

  const OTPScreen({super.key, required this.email});

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen> {
  final _otpControllers = List.generate(6, (_) => TextEditingController());
  final _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isError = false;
  bool _isTimerActive = true;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sendOTP();
  }

  void _startTimer() {
    _secondsLeft = 60;
    _isTimerActive = true;
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_secondsLeft == 0) {
        setState(() {
          _isTimerActive = false;
        });
        timer.cancel();
      } else {
        setState(() {
          _secondsLeft--;
        });
      }
    });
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

  Future<void> _sendOTP() async {
    final inter = await _checkInter();
    if (inter) {
      return;
    }

    try {
      await Supabase.instance.client.auth.signInWithOtp(email: widget.email);
      setState(() {
        _isTimerActive = true;
        _secondsLeft = 60;
      });
      _startTimer();
      if (mounted) {
        _showMessage('Код отправлен.');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Ошибка при отправке кода.');
      }
    }
  }

  Future<void> _verifyOTP() async {
    final otp = _otpControllers.map((c) => c.text).join();
    try {
      final res = await Supabase.instance.client.auth.verifyOTP(
        email: widget.email,
        token: otp,
        type: OtpType.email,
      );

      if (res.user != null) {
        setState(() => _isError = false);
        _showPhraseDialog();
      } else {
        setState(() => _isError = true);
      }
    } catch (e) {
      setState(() => _isError = true);
    }
  }

  void _showPhraseDialog() {
    final phraseController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Введите фразу', style: AppTheme.h1),
        content: InputField(label: '', controller: phraseController, hint: 'Например: "Я люблю собак"'),
        actions: [
          PrimaryButton(onPressed: () {
              Navigator.pop(context);
              _generatePassword(phraseController.text);
            }, text: 'Сгенерировать'),
        ],
      ),
    );
  }

  void _generatePassword(String phrase) async {
    final bytes = utf8.encode(phrase);
    final digest = sha256.convert(bytes);
    final password = digest.toString().substring(0, 12);

    try{
      await Supabase.instance.client.auth.updateUser(UserAttributes(password: password));
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('Ваш новый пароль', style: AppTheme.h1,),
          content: SelectableText(
            password,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          actions: [
            PrimaryButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: password));
                Navigator.pop(context);
                _showMessage('Пароль скопирован');
              },
              text: 'Скопировать',
            ),
          ],
        ),
      );
    }
    catch (e) {
      showDialog(context: context, builder: (_) => AlertDialog(content: Text('Ошибка подключения', style: AppTheme.h1), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],));
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.padding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Введите 6-значный код из письма', style: AppTheme.h1,),
              SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (index) {
                  return SizedBox(
                    width: 45,
                    child: TextField(
                      controller: _otpControllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: TextStyle(fontSize: 20),
                      decoration: InputDecoration(
                        counterText: '',
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: _isError ? AppTheme.error : AppTheme.textSecondary,
                            width: 2,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: _isError ? AppTheme.error : AppTheme.primary,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < 5) {
                          _focusNodes[index + 1].requestFocus();
                        } else if (index == 5) {
                          _focusNodes[index].unfocus();
                          _verifyOTP();
                        }
                      },
                    ),
                  );
                }),
              ),
              SizedBox(height: 24),
              if (_isTimerActive)
                Text('Повторно через 00:${_secondsLeft.toString().padLeft(2, '0')}', style: AppTheme.body,)
              else
                SecondaryButton(onPressed: _sendOTP, text: 'Отправить код ещё раз'),
              SizedBox(height: 16),
              SecondaryButton(onPressed: () => Navigator.pushNamed(context, AppRouter.login), text: 'Вернуться к входу'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }
}
