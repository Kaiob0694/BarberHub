import 'package:flutter/material.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'presentation/pages/login_page.dart';

class BarberApp extends StatelessWidget {
  const BarberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: nomeApp,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.escuro,
      // A primeira tela do sistema é o login.
      home: const LoginPage(),
    );
  }
}
