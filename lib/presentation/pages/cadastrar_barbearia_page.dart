import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/foto_upload.dart';
import '../../data/repositories/app_repository.dart';
import '../../data/repositories/repository_provider.dart';
import '../state/abas.dart';
import '../widgets/mensagem_erro.dart';
import '../widgets/opcao_chip.dart';
import '../widgets/seletor_fotos.dart';
import 'barbeiro_shell.dart';

/// Cadastro da barbearia. Aberto pela tela de login, ele cria também a conta
/// do dono; se a pessoa já estiver logada, só pede os dados da barbearia.
class CadastrarBarbeariaPage extends StatefulWidget {
  const CadastrarBarbeariaPage({super.key});

  @override
  State<CadastrarBarbeariaPage> createState() => _CadastrarBarbeariaPageState();
}

class _CadastrarBarbeariaPageState extends State<CadastrarBarbeariaPage> {
  final _form = GlobalKey<FormState>();

  // Conta do dono (só quando não há ninguém logado)
  final _donoNome = TextEditingController();
  final _donoEmail = TextEditingController();
  final _donoTelefone = TextEditingController();
  final _senha = TextEditingController();
  final _confirmar = TextEditingController();

  // Barbearia
  final _nome = TextEditingController();
  final _endereco = TextEditingController();
  final _cidade = TextEditingController();
  final _telefone = TextEditingController();
  final _abre = TextEditingController(text: '9');
  final _fecha = TextEditingController(text: '19');
  final _servico = TextEditingController(text: 'Corte de cabelo');
  final _duracao = TextEditingController(text: '30');
  final _preco = TextEditingController(text: '40');
  final Set<int> _dias = {1, 2, 3, 4, 5, 6};
  List<FotoUpload> _fotos = [];
  bool _salvando = false;
  String? _erro;

  bool get _logado => repository.usuarioAtual != null;

  @override
  void dispose() {
    for (final c in [
      _donoNome,
      _donoEmail,
      _donoTelefone,
      _senha,
      _confirmar,
      _nome,
      _endereco,
      _cidade,
      _telefone,
      _abre,
      _fecha,
      _servico,
      _duracao,
      _preco,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_form.currentState!.validate()) return;
    final abre = int.parse(_abre.text.trim());
    final fecha = int.parse(_fecha.text.trim());
    if (abre >= fecha || _dias.isEmpty) {
      setState(() => _erro = 'Confira o horário e os dias de atendimento.');
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      // Se uma tentativa anterior já criou a conta, não cria de novo.
      if (!_logado) {
        await repository.cadastrar(
          nome: _donoNome.text,
          email: _donoEmail.text,
          telefone: _donoTelefone.text,
          senha: _senha.text,
        );
      }
      final salvas = await repository.cadastrarBarbearia(
        nome: _nome.text,
        endereco: _endereco.text,
        cidade: _cidade.text,
        telefone: _telefone.text,
        abreMin: abre * 60,
        fechaMin: fecha * 60,
        dias: _dias,
        servico: _servico.text,
        duracaoMin: int.parse(_duracao.text.trim()),
        preco: double.parse(_preco.text.trim().replaceAll(',', '.')),
        fotos: _fotos,
      );
      if (!mounted) return;
      if (salvas < _fotos.length) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Barbearia cadastrada, mas ${_fotos.length - salvas} foto(s) '
              'não foram enviadas.',
            ),
          ),
        );
      }
      abaAtual.value = 0;
      abaBarbeiro.value = 0;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const BarbeiroShell()),
        (route) => false,
      );
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = e.mensagem;
        _salvando = false;
      });
    }
  }

  Widget _titulo(String texto, {String? apoio}) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          if (apoio != null)
            Text(apoio, style: const TextStyle(color: AppColors.suave)),
        ],
      ),
    );
  }

  Widget _campo(
    TextEditingController controle,
    String rotulo, {
    bool Function(String)? valido,
    TextInputType? teclado,
    bool senha = false,
    bool opcional = false,
    String? Function(String?)? validador,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controle,
        obscureText: senha,
        keyboardType: teclado,
        decoration: InputDecoration(
          labelText: rotulo,
          border: const OutlineInputBorder(),
        ),
        validator: validador ??
            (v) {
              final texto = (v ?? '').trim();
              if (texto.isEmpty) return opcional ? null : 'Preencha este campo.';
              if (valido != null && !valido(texto)) return 'Valor inválido.';
              return null;
            },
      ),
    );
  }

  static bool _hora(String t) {
    final n = int.tryParse(t);
    return n != null && n >= 0 && n <= 24;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar minha barbearia')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_erro != null) MensagemErro(_erro!),
                  if (!_logado) ...[
                    _titulo(
                      'Seus dados',
                      apoio: 'Com este e-mail e senha você acessa o painel.',
                    ),
                    _campo(
                      _donoNome,
                      'Seu nome completo',
                      validador: (v) => (v == null || v.trim().length < 3)
                          ? 'Informe seu nome completo.'
                          : null,
                    ),
                    _campo(
                      _donoEmail,
                      'E-mail',
                      teclado: TextInputType.emailAddress,
                      validador: (v) => (v == null || !v.contains('@'))
                          ? 'Informe um e-mail válido.'
                          : null,
                    ),
                    _campo(
                      _donoTelefone,
                      'Seu telefone (opcional)',
                      teclado: TextInputType.phone,
                      opcional: true,
                    ),
                    _campo(
                      _senha,
                      'Senha (mín. 8 caracteres)',
                      senha: true,
                      validador: (v) => (v == null || v.length < 8)
                          ? 'A senha deve ter pelo menos 8 caracteres.'
                          : null,
                    ),
                    _campo(
                      _confirmar,
                      'Confirmar senha',
                      senha: true,
                      validador: (v) =>
                          v != _senha.text ? 'As senhas não conferem.' : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  _titulo('Sua barbearia'),
                  _campo(_nome, 'Nome da barbearia'),
                  _campo(_endereco, 'Endereço'),
                  _campo(_cidade, 'Cidade'),
                  _campo(_telefone, 'Telefone', teclado: TextInputType.phone),
                  const SizedBox(height: 8),
                  _titulo(
                    'Fotos',
                    apoio: 'Mostre o ambiente, os cortes e a fachada (opcional).',
                  ),
                  SeletorFotos(
                    fotos: _fotos,
                    aoMudar: (novas) => setState(() => _fotos = novas),
                  ),
                  const SizedBox(height: 22),
                  _titulo('Funcionamento'),
                  _campo(
                    _abre,
                    'Abre às (hora, ex.: 9)',
                    valido: _hora,
                    teclado: TextInputType.number,
                  ),
                  _campo(
                    _fecha,
                    'Fecha às (hora, ex.: 19)',
                    valido: _hora,
                    teclado: TextInputType.number,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        OpcaoChip(
                          texto: nomeDiaSemana(d),
                          selecionado: _dias.contains(d),
                          aoSelecionar: () => setState(() {
                            if (!_dias.remove(d)) _dias.add(d);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _titulo('Primeiro serviço'),
                  _campo(_servico, 'Nome do serviço'),
                  _campo(
                    _duracao,
                    'Duração (minutos)',
                    teclado: TextInputType.number,
                    valido: (t) => (int.tryParse(t) ?? 0) > 0,
                  ),
                  _campo(
                    _preco,
                    'Preço (R\$)',
                    teclado: const TextInputType.numberWithOptions(decimal: true),
                    valido: (t) =>
                        (double.tryParse(t.replaceAll(',', '.')) ?? -1) >= 0,
                  ),
                  const SizedBox(height: 6),
                  FilledButton(
                    onPressed: _salvando ? null : _salvar,
                    child: Text(_salvando ? 'Salvando...' : 'Cadastrar'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
