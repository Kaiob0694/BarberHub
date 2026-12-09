import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/barbeiro.dart';

/// Foto de perfil redonda do barbeiro. Sem foto (ou se ela não carregar),
/// mostra a inicial do nome.
class AvatarBarbeiro extends StatelessWidget {
  const AvatarBarbeiro({
    super.key,
    required this.barbeiro,
    this.tamanho = 44,
    this.aoTocar,
  });

  final Barbeiro barbeiro;
  final double tamanho;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final claro = tema.brightness == Brightness.light;
    final cores = tema.colorScheme;
    final destaque = claro ? cores.primary : AppColors.destaque;
    final inicial = barbeiro.nome.trim().isEmpty
        ? '?'
        : barbeiro.nome.trim().substring(0, 1).toUpperCase();

    final fallback = Container(
      alignment: Alignment.center,
      color: claro ? cores.primaryContainer : AppColors.superficie2,
      child: Text(
        inicial,
        style: TextStyle(
          color: destaque,
          fontSize: tamanho * 0.42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final Widget imagem;
    if (barbeiro.fotoLocal != null) {
      imagem = Image.memory(
        barbeiro.fotoLocal!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else if (barbeiro.fotoUrl != null && barbeiro.fotoUrl!.isNotEmpty) {
      imagem = Image.network(
        barbeiro.fotoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      );
    } else {
      imagem = fallback;
    }

    final circulo = Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: destaque, width: 1.5),
      ),
      child: ClipOval(child: imagem),
    );

    if (aoTocar == null) return circulo;
    return GestureDetector(onTap: aoTocar, child: circulo);
  }
}

/// Abre a foto do barbeiro em tamanho grande.
void ampliarFotoBarbeiro(BuildContext context, Barbeiro barbeiro) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.superficie,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarBarbeiro(barbeiro: barbeiro, tamanho: 220),
            const SizedBox(height: 14),
            Text(
              barbeiro.nome,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    ),
  );
}
