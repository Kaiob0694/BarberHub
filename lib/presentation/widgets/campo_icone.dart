import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Campo de texto com ícone à esquerda (e botão de mostrar/ocultar quando é senha).
class CampoIcone extends StatefulWidget {
  const CampoIcone({
    super.key,
    required this.controller,
    required this.hint,
    required this.icone,
    this.senha = false,
    this.teclado,
    this.validator,
    this.acao,
    this.aoEnviar,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icone;
  final bool senha;
  final TextInputType? teclado;
  final String? Function(String?)? validator;
  final TextInputAction? acao;
  final VoidCallback? aoEnviar;

  @override
  State<CampoIcone> createState() => _CampoIconeState();
}

class _CampoIconeState extends State<CampoIcone> {
  bool _oculto = true;

  OutlineInputBorder _borda(Color cor) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: cor),
      );

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.senha && _oculto,
      keyboardType: widget.teclado,
      textInputAction: widget.acao,
      validator: widget.validator,
      onFieldSubmitted: (_) => widget.aoEnviar?.call(),
      style: const TextStyle(color: AppColors.texto),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: const TextStyle(color: AppColors.suave),
        prefixIcon: Icon(widget.icone, color: AppColors.suave),
        suffixIcon: widget.senha
            ? IconButton(
                icon: Icon(
                  _oculto ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: AppColors.suave,
                ),
                onPressed: () => setState(() => _oculto = !_oculto),
              )
            : null,
        filled: true,
        fillColor: AppColors.campo,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: _borda(AppColors.vidroBorda),
        enabledBorder: _borda(AppColors.vidroBorda),
        focusedBorder: _borda(AppColors.destaque),
        errorBorder: _borda(AppColors.erro),
        focusedErrorBorder: _borda(AppColors.erro),
      ),
    );
  }
}
