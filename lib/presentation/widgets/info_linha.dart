import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Linha pequena com ícone + texto (endereço, horário, telefone).
class InfoLinha extends StatelessWidget {
  const InfoLinha({super.key, required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icone, size: 17, color: AppColors.suave),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(color: AppColors.suave, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
