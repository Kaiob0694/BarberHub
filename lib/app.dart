import 'package:flutter/material.dart';

import 'core/avisos_push.dart';
import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'presentation/pages/tela_inicial.dart';

class BarberApp extends StatelessWidget {
  const BarberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: nomeApp,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: AvisosPush.mensageiro,
      theme: AppTheme.escuro,
      // Login, ou direto para dentro se a sessão ainda estiver salva.
      home: telaInicial(),
    );
  }
}
