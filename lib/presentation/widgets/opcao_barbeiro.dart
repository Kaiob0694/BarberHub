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
    final tema = Theme.of(context);
    final claro = tema.brightness == Brightness.light;
    final cores = tema.colorScheme;
    final destaque = claro ? cores.primary : AppColors.destaque;
    final fundo = claro ? cores.surface : AppColors.superficie;
    final borda = claro ? cores.outlineVariant : AppColors.borda;
    final textoSelecionado =
        claro ? cores.onPrimary : AppColors.textoSobreDestaque;
    final textoNormal = claro ? cores.onSurface : AppColors.texto;
    return Material(
      color: selecionado ? destaque : fundo,
      shape: StadiumBorder(
        side: BorderSide(
          color: selecionado ? destaque : borda,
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
                  color: selecionado ? textoSelecionado : textoNormal,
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
