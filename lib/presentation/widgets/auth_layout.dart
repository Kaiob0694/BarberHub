import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import 'vidro_card.dart';

/// Estrutura das telas de login/cadastro: fundo escuro, texto de destaque
/// à esquerda e cartão translúcido à direita (em telas estreitas, um embaixo do outro).
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          // Para usar uma foto de fundo, adicione em assets/ e troque por DecorationImage.
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2A2112), AppColors.fundo, AppColors.fundo],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final largo = constraints.maxWidth >= 800;
              final cartao = ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: VidroCard(child: child),
              );

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 1080,
                      minHeight: math.max(0, constraints.maxHeight - 64),
                    ),
                    child: largo
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Expanded(flex: 6, child: AuthHero()),
                              const SizedBox(width: 48),
                              Flexible(
                                flex: 5,
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: cartao,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const AuthHero(compacto: true),
                              const SizedBox(height: 28),
                              cartao,
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class AuthHero extends StatelessWidget {
  const AuthHero({super.key, this.compacto = false});

  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          height: compacto ? 150 : 240,
          fit: BoxFit.contain,
          semanticLabel: nomeApp,
          // Se a imagem não carregar, volta a mostrar o nome em texto.
          errorBuilder: (_, __, ___) => Text(
            nomeApp.toUpperCase(),
            style: const TextStyle(
              color: AppColors.destaque,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: compacto ? 34 : 56,
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: AppColors.texto,
            ),
            children: const [
              TextSpan(text: 'Seu corte,\nna hora '),
              TextSpan(text: 'certa', style: TextStyle(color: AppColors.destaque)),
              TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Escolha a barbearia, o barbeiro e o horário em poucos toques. '
          'Sem fila, sem ligação, sem espera.',
          style: TextStyle(color: Color(0xFFC4C4CC), fontSize: 16, height: 1.5),
        ),
      ],
    );
  }
}
