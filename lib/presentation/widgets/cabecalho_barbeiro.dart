import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/barbeiro.dart';
import 'avatar_barbeiro.dart';

class CabecalhoBarbeiro extends StatelessWidget {
  const CabecalhoBarbeiro({
    super.key,
    required this.barbeiro,
    this.barbearia,
    this.enviandoFoto = false,
    this.acoes = const [],
  });

  final Barbeiro barbeiro;
  final String? barbearia;
  final bool enviandoFoto;
  final List<Widget> acoes;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final amplo = constraints.maxWidth >= 600;
        final tamanhoFoto = amplo ? 76.0 : 56.0;
        final nomeBarbearia = barbearia?.trim();

        final comandos = Wrap(
          spacing: 8,
          runSpacing: 4,
          children: acoes,
        );

        return DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.superficie,
            border: Border.all(color: AppColors.borda),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: EdgeInsets.all(amplo ? 24 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        AvatarBarbeiro(
                            barbeiro: barbeiro, tamanho: tamanhoFoto),
                        if (enviandoFoto)
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black54,
                              ),
                              child: Center(
                                child: SizedBox.square(
                                  dimension: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    semanticsLabel: 'Atualizando foto',
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(width: amplo ? 20 : 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            barbeiro.nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.texto,
                              fontSize: amplo ? 26 : 22,
                              fontWeight: FontWeight.w700,
                              height: 1.15,
                            ),
                          ),
                          if (nomeBarbearia != null &&
                              nomeBarbearia.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              nomeBarbearia,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.suave,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (amplo && acoes.isNotEmpty) ...[
                      const SizedBox(width: 20),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * .46,
                        ),
                        child: comandos,
                      ),
                    ],
                  ],
                ),
                if (!amplo && acoes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  comandos,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
