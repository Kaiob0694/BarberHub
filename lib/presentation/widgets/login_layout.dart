import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';

class LoginLayout extends StatelessWidget {
  const LoginLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.75, -0.85),
            radius: 1.25,
            colors: [Color(0xFF2B2118), AppColors.fundo],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              final largo = viewport.maxWidth >= 800;
              final espacoVertical = largo ? 32.0 : 16.0;
              final espacoHorizontal = largo ? 32.0 : 16.0;
              final largura = math.min(
                largo ? 1000.0 : 470.0,
                math.max(0.0, viewport.maxWidth - 2 * espacoHorizontal),
              );

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: espacoHorizontal,
                  vertical: espacoVertical,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0.0,
                      viewport.maxHeight - 2 * espacoVertical,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: largura,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.superficie,
                        border: Border.all(color: AppColors.borda),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 36,
                            offset: Offset(0, 16),
                          ),
                        ],
                      ),
                      child: _conteudo(
                        largo: largo,
                        largura: math.max(0.0, largura - 2),
                      ),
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

  Widget _conteudo({required bool largo, required double largura}) {
    final formulario = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: largo ? 36 : 20,
        vertical: largo ? 28 : 22,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Image.asset(
              'assets/images/logo.png',
              height: largo ? 112 : 88,
              fit: BoxFit.contain,
              semanticLabel: nomeApp,
              errorBuilder: (_, _, _) => const Text(
                nomeApp,
                style: TextStyle(
                  color: AppColors.destaque,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );

    if (!largo) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: math.min(180, largura * 0.50),
            child: const _FotoDaBarbearia(compacta: true),
          ),
          formulario,
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(right: largura * 0.48, child: const _FotoDaBarbearia()),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Spacer(flex: 52),
            Expanded(flex: 48, child: formulario),
          ],
        ),
      ],
    );
  }
}

class _FotoDaBarbearia extends StatelessWidget {
  const _FotoDaBarbearia({this.compacta = false});

  final bool compacta;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/login_barbearia.jpg',
          alignment: compacta ? const Alignment(0, 0.1) : Alignment.center,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF2B2118)),
        ),
        if (compacta)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0x7717171A)],
                stops: [0.55, 1],
              ),
            ),
          ),
      ],
    );
  }
}
