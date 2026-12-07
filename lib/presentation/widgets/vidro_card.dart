import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Cartão translúcido (efeito vidro) usado nas telas de login e cadastro.
class VidroCard extends StatelessWidget {
  const VidroCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.vidro,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.vidroBorda),
          ),
          child: child,
        ),
      ),
    );
  }
}
