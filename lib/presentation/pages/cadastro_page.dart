import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/auth_layout.dart';
import '../widgets/campo_icone.dart';
import '../widgets/mensagem_erro.dart';
import 'home_shell.dart';

class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  final _form = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _telefone = TextEditingController();
  final _senha = TextEditingController();
  final _confirmar = TextEditingController();
  bool _carregando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _telefone.dispose();
    _senha.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (_carregando || !_form.currentState!.validate()) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await repository.cadastrar(
        nome: _nome.text,
        email: _email.text,
        telefone: _telefone.text,
        senha: _senha.text,
      );
      if (!mounted) return;
      abaAtual.value = 0;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeShell()),
        (route) => false,
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Criar conta',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Leva menos de um minuto.',
              style: TextStyle(color: AppColors.suave),
            ),
            const SizedBox(height: 20),
            if (_erro != null) MensagemErro(_erro!),
            CampoIcone(
              controller: _nome,
              hint: 'Nome completo',
              icone: Icons.person_outline,
              acao: TextInputAction.next,
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Informe seu nome completo.'
                  : null,
            ),
            const SizedBox(height: 14),
            CampoIcone(
              controller: _email,
              hint: 'E-mail',
              icone: Icons.mail_outline,
              teclado: TextInputType.emailAddress,
              acao: TextInputAction.next,
              validator: (v) =>
                  (v == null || !v.contains('@')) ? 'Informe um e-mail válido.' : null,
            ),
            const SizedBox(height: 14),
            CampoIcone(
              controller: _telefone,
              hint: 'Telefone (opcional)',
              icone: Icons.phone_outlined,
              teclado: TextInputType.phone,
              acao: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            CampoIcone(
              controller: _senha,
              hint: 'Senha (mín. 8 caracteres)',
              icone: Icons.lock_outline,
              senha: true,
              acao: TextInputAction.next,
              validator: (v) => (v == null || v.length < 8)
                  ? 'A senha deve ter pelo menos 8 caracteres.'
                  : null,
            ),
            const SizedBox(height: 14),
            CampoIcone(
              controller: _confirmar,
              hint: 'Confirmar senha',
              icone: Icons.lock_outline,
              senha: true,
              acao: TextInputAction.done,
              aoEnviar: _cadastrar,
              validator: (v) =>
                  v != _senha.text ? 'As senhas não conferem.' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _carregando ? null : _cadastrar,
              child: _carregando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Criar conta'),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Já tem conta?', style: TextStyle(color: AppColors.suave)),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Entrar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
