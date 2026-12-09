import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/barbeiro.dart';
import 'avatar_barbeiro.dart';

/// Opção selecionável de barbeiro: foto de perfil + nome.
class OpcaoBarbeiro extends StatelessWidget {
  const OpcaoBarbeiro({
    super.key,
    required this.barbeiro,
    required this.selecionado,
    required this.aoSelecionar,
  });

  final Barbeiro barbeiro;
  final bool selecionado;
  final VoidCallback aoSelecionar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? AppColors.destaque : AppColors.superficie,
      shape: StadiumBorder(
        side: BorderSide(
          color: selecionado ? AppColors.destaque : AppColors.borda,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoSelecionar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AvatarBarbeiro(barbeiro: barbeiro, tamanho: 32),
              const SizedBox(width: 8),
              Text(
                barbeiro.nome,
                style: TextStyle(
                  color: selecionado
                      ? AppColors.textoSobreDestaque
                      : AppColors.texto,
                  fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
