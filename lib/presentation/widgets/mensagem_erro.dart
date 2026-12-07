import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class MensagemErro extends StatelessWidget {
  const MensagemErro(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x1AE5604F),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x66E5604F)),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: Color(0xFFF3A89D), fontSize: 14),
      ),
    );
  }
}
