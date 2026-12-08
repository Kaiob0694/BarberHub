import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/barbearia.dart';

/// Foto de número [i] da barbearia (nuvem ou, no modo demonstração, memória).
ImageProvider imagemDaFoto(Barbearia b, int i) {
  if (i < b.fotos.length) return NetworkImage(b.fotos[i]);
  return MemoryImage(b.fotosLocais[i - b.fotos.length]);
}

/// Quadrado com a inicial da barbearia, usado quando não há foto
/// (ou quando ela não carrega).
class InicialBarbearia extends StatelessWidget {
  const InicialBarbearia({super.key, required this.nome});

  final String nome;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A2112), AppColors.superficie],
        ),
      ),
      child: Text(
        nome.isEmpty ? '?' : nome.substring(0, 1).toUpperCase(),
        style: const TextStyle(
          color: AppColors.destaque,
          fontSize: 44,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Abre a foto em tela cheia, com zoom por pinça.
void ampliarFoto(BuildContext context, Barbearia b, int i) {
  showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: Stack(
        children: [
          InteractiveViewer(
            child: Image(image: imagemDaFoto(b, i), fit: BoxFit.contain),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
