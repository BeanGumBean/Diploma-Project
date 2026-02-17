import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:ui_kit/ui_kit.dart';
import 'dart:io';

class CheckoutScreen extends StatefulWidget{
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutState();
}

class _CheckoutState extends State<CheckoutScreen> {
  final _adressCtl = TextEditingController();
  final _adressFocus = FocusNode();
  bool _isLoading = false;

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void initState(){
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    try {
      await InternetAddress.lookup('google.com');
    }
    catch (e) {
      if (mounted) {
        _showMessage('Нет подключения к интернету');
      }
      return;
    }

    setState (() {
      try {
        _getLocation();
      }
      catch (e) {
        if (mounted) {
          _showMessage('Ошибка подключения');
        }
      }
    });
  }

  Future<void> _getLocation() async {
    setState(() => _isLoading = true);

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled){
      if (mounted) {
        _showMessage('Геолокация отключена.');
      }
      setState(() => _isLoading = false);
      await Geolocator.openLocationSettings();
      return;
    }

    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      if (mounted) {
        _showMessage('Нет доступа к геолокации.');
      }
      setState(() => _isLoading = false);
      await Geolocator.openAppSettings();
      return;
    }

    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10));

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    final place = placemarks.first;

    final address = '${place.country}, ${place.administrativeArea}, ${place.locality}, ${place.street ?? ''} ${place.subThoroughfare ?? ''}';

    _adressCtl.text = address;

    setState(() => _isLoading = false);
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppHeader(title: 'Получение заказа', onBack: () => Navigator.pop(context)),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.padding),
          child: Center(
            child: SingleChildScrollView( 
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 24,),
              InputField(label: 'Адрес', controller: _adressCtl, focusNode: _adressFocus),
              SizedBox(height: 24,),
              SecondaryButton(text: _isLoading ? '...' : 'Получить геолокацию', onPressed: _isLoading ? null : _getLocation,),
              SizedBox(height: 24,),
              PrimaryButton(onPressed: () => showDialog(context: context, builder: (_) => 
              AlertDialog(content: Text('Адрес: ${_adressCtl.text}', style: AppTheme.body), actions: [PrimaryButton(onPressed: () => Navigator.pop(context), text: 'ОК')],)), text: 'Подтвердить'),
            ],
          ),))
      )));
  }

  @override
  void dispose() {
    _adressFocus.dispose();
    _adressCtl.dispose();
    super.dispose();
  }
}