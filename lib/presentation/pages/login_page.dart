import 'package:flutter/material.dart';

import '../../core/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../widgets/auth_layout.dart';
import '../widgets/campo_icone.dart';
import '../widgets/mensagem_erro.dart';
import 'cadastrar_barbearia_page.dart';
import 'cadastro_page.dart';
import 'tela_inicial.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _carregando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_carregando || !_form.currentState!.validate()) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await repository.entrar(_email.text, _senha.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => telaInicial()),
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
              'Entrar',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Acesse sua conta para agendar.',
              style: TextStyle(color: AppColors.suave),
            ),
            const SizedBox(height: 20),
            if (_erro != null) MensagemErro(_erro!),
            CampoIcone(
              controller: _email,
              hint: 'Seu e-mail',
              icone: Icons.mail_outline,
              teclado: TextInputType.emailAddress,
              acao: TextInputAction.next,
              validator: (v) =>
                  (v == null || !v.contains('@')) ? 'Informe um e-mail válido.' : null,
            ),
            const SizedBox(height: 14),
            CampoIcone(
              controller: _senha,
              hint: 'Sua senha',
              icone: Icons.lock_outline,
              senha: true,
              acao: TextInputAction.done,
              aoEnviar: _entrar,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Informe sua senha.' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _carregando ? null : _entrar,
              child: _carregando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Entrar'),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Ainda não tem conta?',
                  style: TextStyle(color: AppColors.suave),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CadastroPage()),
                  ),
                  child: const Text('Cadastre-se'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Divider(color: AppColors.borda),
            const SizedBox(height: 10),
            const Text(
              'Tem uma barbearia? Apareça para novos clientes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.suave),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CadastrarBarbeariaPage(),
                ),
              ),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Cadastrar minha barbearia'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            if (!supabaseConfigurado) ...const [
              SizedBox(height: 4),
              Text(
                'Modo demonstração (senha 12345678)\n'
                'Cliente: demo@barbearia.com\n'
                'Barbeiro: barbeiro@barbearia.com',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.suave, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
