import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Opção selecionável (serviço, barbeiro, horário).
class OpcaoChip extends StatelessWidget {
  const OpcaoChip({
    super.key,
    required this.texto,
    required this.selecionado,
    required this.aoSelecionar,
  });

  final String texto;
  final bool selecionado;
  final VoidCallback aoSelecionar;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(texto),
      selected: selecionado,
      showCheckmark: false,
      onSelected: (_) => aoSelecionar(),
      selectedColor: AppColors.destaque,
      backgroundColor: AppColors.superficie,
      side: BorderSide(color: selecionado ? AppColors.destaque : AppColors.borda),
      labelStyle: TextStyle(
        color: selecionado ? AppColors.textoSobreDestaque : AppColors.texto,
        fontWeight: selecionado ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}
