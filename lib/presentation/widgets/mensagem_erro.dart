import 'package:flutter/material.dart';

class MensagemErro extends StatelessWidget {
  const MensagemErro(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final claro = tema.brightness == Brightness.light;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            claro ? tema.colorScheme.errorContainer : const Color(0x1AE5604F),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: claro ? tema.colorScheme.error : const Color(0x66E5604F)),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: claro
              ? tema.colorScheme.onErrorContainer
              : const Color(0xFFF3A89D),
          fontSize: 14,
        ),
      ),
    );
  }
}
