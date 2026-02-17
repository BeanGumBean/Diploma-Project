import 'package:flutter/material.dart';

import 'screens/login.dart';
import 'screens/register.dart';
import 'screens/productc.dart';
import 'screens/forgot_pass.dart';
import 'screens/checkout.dart';
import 'screens/history.dart';
import 'screens/profile.dart';
import 'screens/ai.dart';

class AppRouter {
  static const login = '/login';
  static const register = '/register';
  static const products = '/productc';
  static const forgot = '/forgot_pass';
  static const checkout = '/checkout';
  static const history = '/history';
  static const profile = '/profile';
  static const ai = '/ai';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return MaterialPageRoute(builder: (_) => LoginScreen());
      case register:
        return MaterialPageRoute(builder: (_) => RegisterScreen());
      case products:
        return MaterialPageRoute(builder: (_) => ProductcScreen());
      case forgot:
        return MaterialPageRoute(builder: (_) => ForgotScreen());
      case checkout:
        return MaterialPageRoute(builder: (_) => CheckoutScreen());
      case history:
        return MaterialPageRoute(builder: (_) => HistoryScreen());
      case profile:
        return MaterialPageRoute(builder: (_) => ProfileScreen());
      case ai:
        return MaterialPageRoute(builder: (_) => AIScreen());
      default:
        return MaterialPageRoute(builder: (_) => LoginScreen());
    }
  }
}