import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Opção selecionável (serviço, barbeiro, horário).
class OpcaoChip extends StatelessWidget {
  const OpcaoChip({
    super.key,
    required this.texto,
    required this.selecionado,
    required this.aoSelecionar,
    this.avatar,
  });

  final String texto;
  final bool selecionado;
  final VoidCallback aoSelecionar;

  /// Imagem opcional à esquerda do texto (ex.: foto do barbeiro).
  final Widget? avatar;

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
    return ChoiceChip(
      avatar: avatar,
      avatarBoxConstraints:
          avatar == null ? null : BoxConstraints.tight(const Size.square(28)),
      label: Text(texto),
      selected: selecionado,
      showCheckmark: false,
      onSelected: (_) => aoSelecionar(),
      selectedColor: destaque,
      backgroundColor: fundo,
      side: BorderSide(color: selecionado ? destaque : borda),
      labelStyle: TextStyle(
        color: selecionado ? textoSelecionado : textoNormal,
        fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}
