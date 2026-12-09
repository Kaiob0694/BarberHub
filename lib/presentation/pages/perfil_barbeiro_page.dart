import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/avisos_push.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/foto_upload.dart';
import '../../data/models/perfil_barbeiro.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/cabecalho_barbeiro.dart';
import '../widgets/info_linha.dart';
import '../widgets/mensagem_erro.dart';
import 'login_page.dart';

/// Perfil do barbeiro: ele escolhe UMA foto, que aparece para os clientes
/// na barbearia. Escolher outra foto substitui a anterior.
class PerfilBarbeiroPage extends StatefulWidget {
  const PerfilBarbeiroPage({super.key});

  @override
  State<PerfilBarbeiroPage> createState() => _PerfilBarbeiroPageState();
}

class _PerfilBarbeiroPageState extends State<PerfilBarbeiroPage> {
  PerfilBarbeiro? _perfil;
  String? _erro;
  bool _carregando = true;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final perfil = await repository.meuPerfilBarbeiro();
      if (!mounted) return;
      setState(() {
        _perfil = perfil;
        _erro = null;
        _carregando = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _carregando = false;
      });
    }
  }

  Future<void> _escolherFoto() async {
    if (_enviando) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final escolhida = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );
      if (escolhida == null) return; // fechou a galeria sem escolher
      final bytes = await escolhida.readAsBytes();
      if (!mounted) return;
      setState(() => _enviando = true);
      await repository.definirMinhaFoto(
        FotoUpload(bytes: bytes, nome: escolhida.name),
      );
      await _carregar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Foto de perfil atualizada.')),
      );
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir a galeria.')),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _removerFoto() async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remover foto?'),
        content: const Text(
          'Os clientes vão ver só a inicial do seu nome até você escolher outra foto.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _enviando = true);
    try {
      await repository.removerMinhaFoto();
      await _carregar();
      messenger.showSnackBar(const SnackBar(content: Text('Foto removida.')));
    } on RepositoryException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _sair() async {
    // Ainda logado: o banco esquece este aparelho e para de mandar avisos para cá.
    await AvisosPush.parar();
    repository.sair();
    abaBarbeiro.value = 0;
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _perfil;

    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: _carregando
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _carregar,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (_erro != null) MensagemErro(_erro!),
                      if (perfil != null) ..._conteudo(perfil),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  List<Widget> _conteudo(PerfilBarbeiro perfil) {
    final barbeiro = perfil.barbeiro;
    final usuario = repository.usuarioAtual;

    return [
      CabecalhoBarbeiro(
        barbeiro: barbeiro,
        barbearia: perfil.barbearia.nome,
        enviandoFoto: _enviando,
        acoes: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            onPressed: _enviando ? null : _escolherFoto,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(barbeiro.temFoto ? 'Trocar foto' : 'Escolher foto'),
          ),
          if (barbeiro.temFoto)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 44),
                foregroundColor: AppColors.suave,
              ),
              onPressed: _enviando ? null : _removerFoto,
              child: const Text('Remover foto'),
            ),
        ],
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.superficie,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borda),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLinha(
              icone: Icons.place_outlined,
              texto: '${perfil.barbearia.endereco} · ${perfil.barbearia.cidade}',
            ),
            if (usuario != null && usuario.email.isNotEmpty)
              InfoLinha(icone: Icons.mail_outline, texto: usuario.email),
          ],
        ),
      ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: _sair,
        icon: const Icon(Icons.logout),
        label: const Text('Sair da conta'),
      ),
    ];
  }
}
