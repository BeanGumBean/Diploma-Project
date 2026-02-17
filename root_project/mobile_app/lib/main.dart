import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'presentation/app_roter.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://xrnzlsusxbzzsygchdvc.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inhybnpsc3VzeGJ6enN5Z2NoZHZjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTkxMzg3MTQsImV4cCI6MjA3NDcxNDcxNH0.VlDRXdI2JU6uXd0GRhWxnYXQDjT8EE0btqFq9isHKg4'
  ); 
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'D I O',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.primary),
      ),
      initialRoute: AppRouter.login,
      onGenerateRoute: AppRouter.generateRoute,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate
      ],
      supportedLocales: const [
        Locale('ru'),
        Locale('en')
      ],
    );
  }
}
