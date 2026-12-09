import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SininhoNotificacoes extends StatelessWidget {
  const SininhoNotificacoes({
    super.key,
    required this.temNaoLidas,
    required this.aoAbrir,
  });

  final bool temNaoLidas;
  final VoidCallback aoAbrir;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: temNaoLidas ? 'Notificações não lidas' : 'Notificações',
      icon: Badge(
        backgroundColor: AppColors.destaque,
        isLabelVisible: temNaoLidas,
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: aoAbrir,
    );
  }
}
