import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _emailText = '';
  String _phoneText = '';
  final _phoneCtl = TextEditingController();
  final _phoneFocus = FocusNode();
  String _phonePr = '';
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _checkInternet() async {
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

  Future<void> _loadData() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;

    setState(() {
      _emailText = user?.email.toString() ?? '';
      _phoneCtl.text = user?.phone.toString() ?? '';
      _phonePr = _phoneCtl.text;
      _phoneText = _phonePr.isEmpty ? 'Нет телефона' : '+${_phonePr[0]} (${_phonePr[1]}${_phonePr[2]}${_phonePr[3]}) ${_phonePr[4]}${_phonePr[5]}${_phonePr[6]}-${_phonePr[7]}${_phonePr[8]}-${_phonePr[9]}${_phonePr[10]}';
    });
  }

  Future<void> _changeData() async {
    final inter = await _checkInternet();
    if (inter) {
      return;
    }

    final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(title: Text('Внимание', style: AppTheme.h1), content: Text('Изменить данные?', style: AppTheme.body), actions: [
      PrimaryButton(onPressed: () => Navigator.pop(context, true), text: 'Да'), SecondaryButton(onPressed: () => Navigator.pop(context, false), text: 'Отмена')
    ],));
    if (confirm == true) {
      try {
        final dig = _phoneCtl.text.replaceAll(RegExp(r'[^0-9]'), '');

        if (dig.length != 11) {
          if (mounted) {
            _showMessage('Введите корректный телефон');
          }
          return;
        }
        
        if (dig == _phonePr) {
          if (mounted) {
            _showMessage('Телефон не изменился');
          }
          return;
        }
        else {
          setState(() => _isLoading = true);
          if (dig != _phonePr) {
            await Supabase.instance.client.auth.updateUser(UserAttributes(phone: dig));
          }
          _showMessage('Данные изменены');
          setState(() => _isLoading = false);
        }
      }
      catch (e) {
        _showMessage(e.toString());
      }
    }
    else {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppHeader(title: 'Профиль', onBack: () => Navigator.pop(context)),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.padding),
          child: Center(
            child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 24,),
              Icon(Icons.image, size: 100,),
              SizedBox(height: 24,),
              SecondaryButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: Text('Выберите изображение из списка', style: AppTheme.h1), content: Text('Изображений пока нет', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],)), text: 'Сменить фото'),
              SizedBox(height: 24,),
              Row(
                children: [
                  Text('Email: \t $_emailText', style: AppTheme.body),
                ],
              ),
              SizedBox(height: 24,),
              Row(
                children: [
                  _isEditing ? Text('') : Text('Телефон: \t $_phoneText', style: AppTheme.body),
                  IconButton(onPressed: () {setState(() {
                    _isEditing = !_isEditing;
                    _phoneCtl.text = _phoneText;
                  });}, icon: Icon(Icons.edit))
                ],
              ),
              _isEditing ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PhoneInputField(controller: _phoneCtl, focusNode: _phoneFocus),
                  SizedBox(height: 24,),
                  PrimaryButton(onPressed: _isLoading ? null : _changeData, text: _isLoading ? '...' : 'Сохранить')
                ],
              ) : Column(),
            ],
          ),),
      )
    )));
  }

  @override
  void dispose() {
    _phoneFocus.dispose();
    _phoneCtl.dispose();
    super.dispose();
  }
}