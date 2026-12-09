import 'dart:typed_data';

import '../../core/utils/horarios.dart';
import '../../core/utils/whatsapp.dart';
import '../models/agendamento.dart';
import '../models/aviso_agendamento.dart';
import '../models/barbearia.dart';
import '../models/cliente_recepcao.dart';
import '../models/expediente.dart';
import '../models/barbeiro.dart';
import '../models/foto_upload.dart';
import '../models/perfil_barbeiro.dart';
import '../models/servico.dart';
import '../models/usuario.dart';
import 'app_repository.dart';

class _Conta {
  final Usuario usuario;
  final String senha;
  const _Conta(this.usuario, this.senha);
}

/// Implementação em memória, com dados de exemplo.
/// Tudo é perdido ao fechar o app (por enquanto é só para desenvolver as telas).
class MockAppRepository extends AppRepository {
  final List<_Conta> _contas = [
    const _Conta(
      Usuario(id: '1', nome: 'Cliente Demo', email: 'demo@barbearia.com'),
      '12345678',
    ),
    const _Conta(
      Usuario(
        id: _idContaCarlos,
        nome: 'Carlos',
        email: 'barbeiro@barbearia.com',
        ehBarbeiro: true,
      ),
      '12345678',
    ),
    const _Conta(
      Usuario(
        id: '3',
        nome: 'Recepção Demo',
        email: 'recepcao@barbearia.com',
        barbeariaRecepcaoId: 1,
      ),
      '12345678',
    ),
  ];
  final List<Agendamento> _agendamentos = [];
  final Set<int> _avisosLidos = {};
  final Map<int, Expediente> _expedientes = {};
  final Map<int, List<ClienteRecepcao>> _clientesPorUnidade = {};
  int _proximoIdClienteRecepcao = 1;
  final List<({int id, Agendamento reserva, DateTime criadoEm})>
      _avisosCancelamento = [];
  final Set<int> _avisosClienteLidos = {};
  late final List<Barbearia> _barbearias = _criarBarbearias();

  Usuario? _usuario;
  static const String _idContaCarlos = '2';
  static const int _idBarbeiroCarlos = 1;

  /// Conta -> id do barbeiro dela (é o que o painel usa para achar a agenda).
  final Map<String, int> _barbeiroDaConta = {_idContaCarlos: _idBarbeiroCarlos};

  /// Foto de perfil de cada barbeiro (id -> bytes). Só 1 por barbeiro.
  final Map<int, Uint8List> _fotosBarbeiro = {};

  int _proximoIdUsuario = 4;
  int _proximoIdBarbearia = 3;
  int _proximoIdBarbeiro = 5;
  int _proximoIdServico = 7;
  int _proximoIdAgendamento = 100;

  MockAppRepository() {
    _semearAgendamentos();
  }

  static const Duration _latencia = Duration(milliseconds: 350);

  // ---------- Dados de exemplo ----------
  List<Barbearia> _criarBarbearias() {
    return [
      Barbearia(
        id: 1,
        nome: 'Barbearia Navalha de Ouro',
        descricao:
            'Corte clássico, barba na toalha quente e ambiente tranquilo.',
        endereco: 'Rua Exemplo, 100 - Centro',
        cidade: 'Pindamonhangaba',
        telefone: '(12) 99999-0001',
        abreMin: 9 * 60,
        fechaMin: 19 * 60,
        diasAbertos: {1, 2, 3, 4, 5, 6},
        servicos: const [
          Servico(id: 1, nome: 'Corte de cabelo', duracaoMin: 30, preco: 40),
          Servico(id: 2, nome: 'Barba', duracaoMin: 30, preco: 30),
          Servico(id: 3, nome: 'Corte + Barba', duracaoMin: 60, preco: 65),
        ],
        barbeiros: const [
          Barbeiro(id: 1, nome: 'Carlos'),
          Barbeiro(id: 2, nome: 'Rafael'),
        ],
      ),
      Barbearia(
        id: 2,
        nome: 'Old School Barber',
        descricao: 'Estilo retrô, degradês e atendimento com hora marcada.',
        endereco: 'Av. Exemplo, 250 - Jardim',
        cidade: 'Pindamonhangaba',
        telefone: '(12) 99999-0002',
        abreMin: 10 * 60,
        fechaMin: 20 * 60,
        diasAbertos: {2, 3, 4, 5, 6},
        servicos: const [
          Servico(id: 4, nome: 'Corte degradê', duracaoMin: 45, preco: 50),
          Servico(id: 5, nome: 'Barba', duracaoMin: 30, preco: 35),
          Servico(id: 6, nome: 'Corte + Barba', duracaoMin: 75, preco: 80),
        ],
        barbeiros: const [
          Barbeiro(id: 3, nome: 'Bruno'),
          Barbeiro(id: 4, nome: 'Diego'),
        ],
      ),
    ];
  }

  /// Um horário ocupado e dois atendimentos para demonstrar o registro de presença.
  void _semearAgendamentos() {
    final barbearia = _barbearias.first;
    final hoje = DateTime.now();
    final amanha = DateTime(hoje.year, hoje.month, hoje.day + 1);
    final diaAnterior = DateTime(hoje.year, hoje.month, hoje.day - 1);
    final diaAtendido = diaAnterior.weekday == DateTime.sunday
        ? DateTime(hoje.year, hoje.month, hoje.day - 2)
        : diaAnterior;
    _agendamentos.add(
      Agendamento(
        id: 3,
        usuarioId: '0',
        clienteNome: 'João (exemplo)',
        clienteTelefone: '(12) 99999-1234',
        barbearia: barbearia,
        barbeiro: barbearia.barbeiros.first,
        servico: barbearia.servicos[2],
        inicio: DateTime(amanha.year, amanha.month, amanha.day, 10, 0),
        criadoEm: hoje,
      ),
    );
    for (var i = 0; i < 2; i++) {
      _agendamentos.add(
        Agendamento(
          id: i + 1,
          usuarioId: '1',
          clienteNome: 'Cliente Demo',
          barbearia: barbearia,
          barbeiro: barbearia.barbeiros.first,
          servico: barbearia.servicos[i],
          inicio: DateTime(
            diaAtendido.year,
            diaAtendido.month,
            diaAtendido.day,
            14 + i,
          ),
          criadoEm: diaAtendido,
        ),
      );
    }
  }

  // ---------- Autenticação ----------
  @override
  Usuario? get usuarioAtual => _usuario;

  @override
  Future<Usuario> entrar(String email, String senha) async {
    await Future<void>.delayed(_latencia);
    final emailLimpo = email.trim().toLowerCase();
    for (final conta in _contas) {
      if (conta.usuario.email == emailLimpo && conta.senha == senha) {
        _usuario = conta.usuario;
        notifyListeners();
        return conta.usuario;
      }
    }
    throw const RepositoryException('E-mail ou senha incorretos.');
  }

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    String? telefone,
    required String senha,
  }) async {
    await Future<void>.delayed(_latencia);
    final emailLimpo = email.trim().toLowerCase();
    if (_contas.any((c) => c.usuario.email == emailLimpo)) {
      throw const RepositoryException('Este e-mail já está cadastrado.');
    }
    final usuario = Usuario(
      id: '${_proximoIdUsuario++}',
      nome: nome.trim(),
      email: emailLimpo,
      telefone: (telefone == null || telefone.trim().isEmpty) ? null : telefone.trim(),
    );
    _contas.add(_Conta(usuario, senha));
    _usuario = usuario;
    notifyListeners();
    return usuario;
  }

  @override
  void sair() {
    _usuario = null;
    notifyListeners();
  }

  // ---------- Barbearias ----------
  @override
  Future<List<Barbearia>> listarBarbearias({String busca = ''}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final termo = busca.trim().toLowerCase();
    return _barbearias
        .where((b) {
          return termo.isEmpty ||
              b.nome.toLowerCase().contains(termo) ||
              b.cidade.toLowerCase().contains(termo) ||
              b.endereco.toLowerCase().contains(termo);
        })
        .map(_comFotosDosBarbeiros)
        .toList();
  }

  Barbeiro _comFoto(Barbeiro b) => Barbeiro(
        id: b.id,
        nome: b.nome,
        fotoUrl: b.fotoUrl,
        fotoLocal: _fotosBarbeiro[b.id] ?? b.fotoLocal,
      );

  Barbearia _comFotosDosBarbeiros(Barbearia b) =>
      b.comBarbeiros([for (final barbeiro in b.barbeiros) _comFoto(barbeiro)]);

  // ---------- Perfil do barbeiro ----------
  int? get _meuBarbeiroId {
    final usuario = _usuario;
    if (usuario == null || !usuario.ehBarbeiro) return null;
    return _barbeiroDaConta[usuario.id];
  }

  @override
  Future<PerfilBarbeiro?> meuPerfilBarbeiro() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final id = _meuBarbeiroId;
    if (id == null) return null;
    for (final barbearia in _barbearias) {
      for (final barbeiro in barbearia.barbeiros) {
        if (barbeiro.id == id) {
          return PerfilBarbeiro(
            barbeiro: _comFoto(barbeiro),
            barbearia: _comFotosDosBarbeiros(barbearia),
          );
        }
      }
    }
    return null;
  }

  @override
  Future<void> definirMinhaFoto(FotoUpload foto) async {
    await Future<void>.delayed(_latencia);
    final id = _meuBarbeiroId;
    if (id == null) {
      throw const RepositoryException('Só barbeiros têm foto de perfil.');
    }
    _fotosBarbeiro[id] = foto.bytes; // substitui a anterior
    notifyListeners();
  }

  @override
  Future<void> removerMinhaFoto() async {
    await Future<void>.delayed(_latencia);
    final id = _meuBarbeiroId;
    if (id == null) return;
    _fotosBarbeiro.remove(id);
    notifyListeners();
  }

  @override
  Future<int> cadastrarBarbearia({
    required String nome,
    required String endereco,
    required String cidade,
    required String telefone,
    required int abreMin,
    required int fechaMin,
    required Set<int> dias,
    required String servico,
    required int duracaoMin,
    required double preco,
    List<FotoUpload> fotos = const [],
  }) async {
    await Future<void>.delayed(_latencia);
    final usuario = _usuario;
    if (usuario == null) {
      throw const RepositoryException('Faça login para cadastrar.');
    }
    if (usuario.ehBarbeiro) {
      throw const RepositoryException('Esta conta já é de um barbeiro.');
    }

    final barbeiro = Barbeiro(id: _proximoIdBarbeiro++, nome: usuario.nome);
    _barbearias.add(
      Barbearia(
        id: _proximoIdBarbearia++,
        nome: nome.trim(),
        descricao: '',
        endereco: endereco.trim(),
        cidade: cidade.trim(),
        telefone: telefone.trim(),
        abreMin: abreMin,
        fechaMin: fechaMin,
        diasAbertos: Set.of(dias),
        servicos: [
          Servico(
            id: _proximoIdServico++,
            nome: servico.trim(),
            duracaoMin: duracaoMin,
            preco: preco,
          ),
        ],
        barbeiros: [barbeiro],
        fotosLocais: [for (final f in fotos) f.bytes],
      ),
    );

    final promovido = Usuario(
      id: usuario.id,
      nome: usuario.nome,
      email: usuario.email,
      telefone: usuario.telefone,
      ehBarbeiro: true,
    );
    final indice = _contas.indexWhere((c) => c.usuario.id == usuario.id);
    if (indice != -1) _contas[indice] = _Conta(promovido, _contas[indice].senha);
    _barbeiroDaConta[usuario.id] = barbeiro.id;
    _usuario = promovido;
    notifyListeners();
    return fotos.length;
  }

  // ---------- Agenda ----------
  @override
  Future<List<String>> horariosDisponiveis({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    int? ignorarAgendamentoId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final podeIgnorar = _agendamentos.any(
      (a) => a.id == ignorarAgendamentoId &&
          _usuario != null &&
          (a.usuarioId == _usuario!.id ||
              a.barbearia.id == _usuario!.barbeariaRecepcaoId),
    );
    return _calcularHorarios(
      barbearia,
      barbeiro,
      servico,
      data,
      ignorarId: podeIgnorar ? ignorarAgendamentoId : null,
    );
  }

  List<String> _calcularHorarios(
    Barbearia barbearia,
    Barbeiro barbeiro,
    Servico servico,
    DateTime data, {
    int? ignorarId,
  }) {
    return calcularHorarios(
      barbearia: barbearia,
      servico: servico,
      data: data,
      expediente: _expedientes[barbeiro.id],
      ocupados: _agendamentos
          .where(
            (a) =>
                a.barbeiro.id == barbeiro.id &&
                a.id != ignorarId &&
                a.status == StatusAgendamento.agendado,
          )
          .map((a) => (inicio: a.inicio, fim: a.fim)),
    );
  }

  @override
  Future<Agendamento> agendar({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    required String hora,
  }) async {
    await Future<void>.delayed(_latencia);
    final usuario = _usuario;
    if (usuario == null) {
      throw const RepositoryException('Faça login para agendar.');
    }

    // Confere de novo no momento de confirmar (outro cliente pode ter pegado).
    final livres = _calcularHorarios(barbearia, barbeiro, servico, data);
    if (!livres.contains(hora)) {
      throw const RepositoryException(
        'Esse horário não está mais disponível. Escolha outro.',
      );
    }

    final agendamento = Agendamento(
      id: _proximoIdAgendamento++,
      usuarioId: usuario.id,
      clienteNome: usuario.nome,
      clienteTelefone: usuario.telefone,
      barbearia: barbearia,
      barbeiro: barbeiro,
      servico: servico,
      inicio: _inicioDoHorario(data, hora),
    );
    _agendamentos.add(agendamento);
    notifyListeners();
    return agendamento;
  }

  DateTime _inicioDoHorario(DateTime data, String hora) {
    final partes = hora.split(':');
    return DateTime(
      data.year,
      data.month,
      data.day,
      int.parse(partes[0]),
      int.parse(partes[1]),
    );
  }

  @override
  Future<void> reagendar(
    Agendamento agendamento, {
    required DateTime data,
    required String hora,
  }) async {
    final inicioAnterior = agendamento.inicio;
    await Future<void>.delayed(_latencia);
    final indice = _agendamentos.indexWhere(
      (a) => a.id == agendamento.id && _usuario != null && a.usuarioId == _usuario!.id,
    );
    if (indice == -1 || !_agendamentos[indice].ehProximo) {
      throw const RepositoryException(
          'Não foi possível reagendar este horário.');
    }

    final atual = _agendamentos[indice];
    if (atual.barbeiro.id != agendamento.barbeiro.id ||
        atual.servico.id != agendamento.servico.id) {
      throw const RepositoryException(
        'Este agendamento mudou. Consulte o horário atualizado.',
      );
    }
    final livres = _calcularHorarios(
      atual.barbearia,
      atual.barbeiro,
      atual.servico,
      data,
      ignorarId: atual.id,
    );
    if (!livres.contains(hora)) {
      throw const RepositoryException(
        'Esse horário não está mais disponível. Escolha outro.',
      );
    }

    final novoInicio = _inicioDoHorario(data, hora);
    if (atual.inicio == novoInicio) return;
    if (atual.inicio != inicioAnterior) {
      throw const RepositoryException(
        'Este agendamento mudou. Consulte o horário atualizado.',
      );
    }

    if (novoInicio.isAfter(DateTime.now().add(const Duration(days: 60)))) {
      throw const RepositoryException(
          'Horário fora do expediente ou já passado.');
    }
    _agendamentos[indice] = Agendamento(
      id: atual.id,
      usuarioId: atual.usuarioId,
      clienteNome: atual.clienteNome,
      clienteTelefone: atual.clienteTelefone,
      barbearia: atual.barbearia,
      barbeiro: atual.barbeiro,
      servico: atual.servico,
      inicio: novoInicio,
      criadoEm: atual.criadoEm,
    );
    notifyListeners();
  }

  @override
  Future<List<Agendamento>> meusAgendamentos() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final usuario = _usuario;
    if (usuario == null) return [];
    final lista = _agendamentos.where((a) => a.usuarioId == usuario.id).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
    return lista;
  }

  @override
  Future<List<Agendamento>> agendaDoBarbeiro(DateTime dia) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final usuario = _usuario;
    final barbeiroId = usuario == null ? null : _barbeiroDaConta[usuario.id];
    if (!(usuario?.ehBarbeiro ?? false) || barbeiroId == null) return [];
    return _agendamentos
        .where(
          (a) =>
              a.barbeiro.id == barbeiroId &&
              a.inicio.year == dia.year &&
              a.inicio.month == dia.month &&
              a.inicio.day == dia.day,
        )
        .toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  @override
  Future<Map<int, int>> diasAgendados(DateTime mes) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final usuario = _usuario;
    final barbeiroId = usuario == null ? null : _barbeiroDaConta[usuario.id];
    if (!(usuario?.ehBarbeiro ?? false) || barbeiroId == null) return {};
    final dias = <int, int>{};
    for (final a in _agendamentos) {
      if (a.barbeiro.id == barbeiroId &&
          a.status != StatusAgendamento.cancelado &&
          a.inicio.year == mes.year &&
          a.inicio.month == mes.month) {
        dias[a.inicio.day] = (dias[a.inicio.day] ?? 0) + 1;
      }
    }
    return dias;
  }

  @override
  Future<void> cancelar(int agendamentoId) async {
    await Future<void>.delayed(_latencia);
    final usuario = _usuario;
    final indice = _agendamentos.indexWhere(
      (a) =>
          a.id == agendamentoId &&
          usuario != null &&
          (a.usuarioId == usuario.id ||
              (usuario.ehBarbeiro &&
                  a.barbeiro.id == _barbeiroDaConta[usuario.id])),
    );
    if (indice == -1 || !_agendamentos[indice].ehProximo) {
      throw const RepositoryException('Não foi possível cancelar este agendamento.');
    }
    final agendamento = _agendamentos[indice];
    agendamento.status = StatusAgendamento.cancelado;
    if (agendamento.usuarioId != null && agendamento.usuarioId != usuario?.id) {
      _avisosCancelamento.add((
        id: _avisosCancelamento.length + 1,
        reserva: agendamento,
        criadoEm: DateTime.now(),
      ));
    }
    notifyListeners();
  }

  @override
  Future<void> registrarPresenca(
    int agendamentoId, {
    required bool compareceu,
  }) async {
    await Future<void>.delayed(_latencia);
    final barbeiroId = _barbeiroDaConta[_usuario?.id];
    final status =
        compareceu ? StatusAgendamento.concluido : StatusAgendamento.falta;
    final indice = _agendamentos.indexWhere(
      (a) => a.id == agendamentoId && a.barbeiro.id == barbeiroId,
    );
    if (indice == -1) {
      throw const RepositoryException('Não foi possível registrar a presença.');
    }
    final agendamento = _agendamentos[indice];
    if (agendamento.status == status) return;
    if (!agendamento.podeRegistrarPresenca) {
      throw const RepositoryException('Não foi possível registrar a presença.');
    }
    agendamento.status = status;
    notifyListeners();
  }

  // ---------- Recepção ----------
  @override
  Future<Barbearia> barbeariaDaRecepcao() async {
    final id = _usuario?.barbeariaRecepcaoId;
    if (id == null) {
      throw const RepositoryException('Sua conta não tem acesso à recepção.');
    }
    return _comFotosDosBarbeiros(_barbearias.firstWhere((b) => b.id == id));
  }

  @override
  Future<List<Agendamento>> agendaDaRecepcao(DateTime dia) async {
    final unidade = await barbeariaDaRecepcao();
    final inicio = DateTime(dia.year, dia.month, dia.day);
    final fim = DateTime(dia.year, dia.month, dia.day + 1);
    return _agendamentos
        .where((a) => a.barbearia.id == unidade.id &&
            !a.inicio.isBefore(inicio) && a.inicio.isBefore(fim))
        .toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }

  @override
  Future<Map<int, Expediente>> expedientesDosBarbeiros(Iterable<int> ids) async => {
    for (final id in ids)
      if (_expedientes.containsKey(id)) id: _expedientes[id]!,
  };

  @override
  Future<ClienteRecepcao?> buscarClienteRecepcao(String telefone) async {
    final unidade = await barbeariaDaRecepcao();
    final numero = normalizarWhatsapp(telefone);
    return (_clientesPorUnidade[unidade.id] ?? const <ClienteRecepcao>[])
        .where((c) => c.telefone == numero).firstOrNull;
  }

  @override
  Future<ClienteRecepcao> cadastrarClienteRecepcao(String nome, String telefone) async {
    final unidade = await barbeariaDaRecepcao();
    final numero = normalizarWhatsapp(telefone);
    final nomeLimpo = nome.trim();
    if (numero == null || numero.isEmpty ||
        nomeLimpo.length < 2 || nomeLimpo.length > 100) {
      throw const RepositoryException('Informe o nome e um telefone válido com DDD.');
    }
    final clientes = _clientesPorUnidade.putIfAbsent(unidade.id, () => []);
    final existente = clientes.where((c) => c.telefone == numero).firstOrNull;
    if (existente != null) {
      if (existente.nome.toLowerCase() != nomeLimpo.toLowerCase()) {
        throw const RepositoryException(
          'Este telefone já está cadastrado. Use a busca para selecionar o cliente.',
        );
      }
      return existente;
    }
    final cliente = ClienteRecepcao(
      id: _proximoIdClienteRecepcao++,
      nome: nomeLimpo,
      telefone: numero,
    );
    clientes.add(cliente);
    return cliente;
  }

  @override
  Future<void> salvarAgendamentoRecepcao({
    required int barbeiroId,
    required int servicoId,
    required DateTime data,
    required String hora,
    String? clienteEmail,
    int? clienteRecepcaoId,
    Agendamento? original,
  }) async {
    await Future<void>.delayed(_latencia);
    final unidade = await barbeariaDaRecepcao();
    final barbeiro = unidade.barbeiros.where((b) => b.id == barbeiroId).firstOrNull;
    final servico = unidade.servicos.where((s) => s.id == servicoId).firstOrNull;
    if (barbeiro == null || servico == null) {
      throw const RepositoryException(
        'Escolha um barbeiro e um serviço da sua unidade.',
      );
    }

    final indice = _agendamentos.indexWhere(
      (a) => a.id == original?.id && a.barbearia.id == unidade.id,
    );
    final atual = indice < 0 ? null : _agendamentos[indice];
    final cliente = _contas.where(
      (c) => c.usuario.email.toLowerCase() == clienteEmail?.trim().toLowerCase(),
    ).firstOrNull?.usuario;
    final presencial = (_clientesPorUnidade[unidade.id] ?? const <ClienteRecepcao>[])
        .where((c) => c.id == clienteRecepcaoId).firstOrNull;
    if (original == null && clienteRecepcaoId != null && presencial == null) {
      throw const RepositoryException('Escolha um cliente da sua unidade.');
    }
    if (original == null && cliente == null && presencial == null) {
      throw const RepositoryException('Nenhum cliente cadastrado com esse e-mail.');
    }
    if (original != null && (atual == null || !atual.ehProximo)) {
      throw const RepositoryException('Não foi possível reagendar este horário.');
    }

    final servicoReserva = atual?.servico.id == servicoId ? atual!.servico : servico;
    final livres = _calcularHorarios(unidade, barbeiro, servicoReserva, data,
        ignorarId: atual?.id);
    if (!livres.contains(hora)) {
      throw const RepositoryException(
        'Esse horário não está mais disponível. Escolha outro.',
      );
    }

    final inicio = _inicioDoHorario(data, hora);
    if (inicio.isAfter(DateTime.now().add(const Duration(days: 60)))) {
      throw const RepositoryException('Escolha um horário futuro nos próximos 60 dias.');
    }
    if (atual != null && original != null) {
      if (atual.inicio == inicio && atual.barbeiro.id == barbeiroId &&
          atual.servico.id == servicoId) return;
      if (atual.inicio != original.inicio ||
          atual.barbeiro.id != original.barbeiro.id ||
          atual.servico.id != original.servico.id) {
        throw const RepositoryException('Este agendamento mudou. Consulte a agenda atualizada.');
      }
    }

    final reserva = Agendamento(
      id: atual?.id ?? _proximoIdAgendamento++,
      usuarioId: atual == null && presencial == null ? cliente?.id : atual?.usuarioId,
      clienteRecepcaoId: atual == null ? presencial?.id : atual.clienteRecepcaoId,
      clienteNome: atual?.clienteNome ?? presencial?.nome ?? cliente!.nome,
      clienteTelefone: atual == null
          ? presencial?.telefone ?? cliente?.telefone
          : atual.clienteTelefone,
      barbearia: unidade,
      barbeiro: barbeiro,
      servico: servicoReserva,
      inicio: inicio,
      criadoEm: atual?.criadoEm,
    );
    if (atual == null) {
      _agendamentos.add(reserva);
    } else {
      _agendamentos[indice] = reserva;
    }
    notifyListeners();
  }

  @override
  Future<void> salvarExpedienteBarbeiro(int barbeiroId, Expediente? turnos) async {
    final unidade = await barbeariaDaRecepcao();
    if (!unidade.barbeiros.any((b) => b.id == barbeiroId)) {
      throw const RepositoryException(
        'Você só pode alterar horários de barbeiros da sua unidade.',
      );
    }

    if (turnos == null) {
      _expedientes.remove(barbeiroId);
    } else {
      for (final MapEntry(key: dia, value: turno) in turnos.entries) {
        if (!unidade.diasAbertos.contains(dia) ||
            turno.abreMin < unidade.abreMin ||
            turno.fechaMin > unidade.fechaMin ||
            turno.abreMin >= turno.fechaMin) {
          throw const RepositoryException(
            'Os turnos devem ficar dentro do expediente da barbearia.',
          );
        }
      }

      final conflito = _agendamentos
          .where((a) => a.barbeiro.id == barbeiroId && a.ehProximo)
          .any((a) {
            final turno = turnos[a.inicio.weekday];
            final dia = DateTime(a.inicio.year, a.inicio.month, a.inicio.day);
            return turno == null ||
                a.inicio.isBefore(dia.add(Duration(minutes: turno.abreMin))) ||
                a.fim.isAfter(dia.add(Duration(minutes: turno.fechaMin)));
          });
      if (conflito) {
        throw const RepositoryException(
          'O novo expediente deixaria reservas futuras de fora. '
          'Ajuste essas reservas antes de editar o turno.',
        );
      }
      _expedientes[barbeiroId] = Map.unmodifiable(turnos);
    }
    notifyListeners();
  }

  // ---------- Avisos ----------
  Iterable<({int id, Agendamento reserva, DateTime criadoEm})>
      get _avisosDoCliente => _avisosCancelamento.reversed.where(
        (aviso) => _usuario != null && aviso.reserva.usuarioId == _usuario!.id,
      );

  Iterable<Agendamento> get _reservasDosMeusAvisos {
    final barbeiroId = _barbeiroDaConta[_usuario?.id];
    return _agendamentos.where((a) => a.barbeiro.id == barbeiroId);
  }

  @override
  Future<List<AvisoAgendamento>> listarAvisos({
    int? antesDe,
    int limite = 30,
    bool doCliente = false,
  }) async {
    if (doCliente) {
      return _avisosDoCliente
          .where((aviso) => antesDe == null || aviso.id < antesDe)
          .take(limite)
          .map((aviso) {
            final a = aviso.reserva;
            return AvisoAgendamento(
              id: aviso.id,
              clienteNome: a.clienteNome,
              barbeiroNome: a.barbeiro.nome,
              barbeariaNome: a.barbearia.nome,
              servicoNome: a.servico.nome,
              inicio: a.inicio,
              criadoEm: aviso.criadoEm,
              status: a.status,
              lido: _avisosClienteLidos.contains(aviso.id),
            );
          }).toList();
    }

    final reservas = _reservasDosMeusAvisos
        .where((a) => antesDe == null || a.id < antesDe)
        .toList()
      ..sort((a, b) => b.id.compareTo(a.id));
    return reservas.take(limite).map((a) => AvisoAgendamento(
      id: a.id,
      clienteNome: a.clienteNome,
      servicoNome: a.servico.nome,
      inicio: a.inicio,
      criadoEm: a.criadoEm,
      status: a.status,
      lido: _avisosLidos.contains(a.id),
    )).toList();
  }

  @override
  Future<bool> temAvisosNaoLidos({bool doCliente = false}) async =>
      doCliente
          ? _avisosDoCliente.any((aviso) => !_avisosClienteLidos.contains(aviso.id))
          : _reservasDosMeusAvisos.any((a) => !_avisosLidos.contains(a.id));

  @override
  Future<void> marcarAvisoLido(
    int id, {
    bool incluirAnteriores = false,
    bool doCliente = false,
  }) async {
    final ids = doCliente
        ? _avisosDoCliente.map((aviso) => aviso.id)
        : _reservasDosMeusAvisos.map((reserva) => reserva.id);
    final lidos = doCliente ? _avisosClienteLidos : _avisosLidos;
    lidos.addAll(ids.where((avisoId) =>
        avisoId == id || (incluirAnteriores && avisoId < id)));
    notifyListeners();
  }

  // No modo demonstração não há servidor: o número só fica na memória.
  final Map<String, String> _whatsappDaConta = {};

  @override
  Future<void> registrarDispositivo(String token, String plataforma) async {}

  @override
  Future<void> removerDispositivo(String token) async {}

  @override
  Future<String?> meuWhatsapp() async {
    final usuario = _usuario;
    return usuario == null ? null : _whatsappDaConta[usuario.id];
  }

  @override
  Future<String?> definirMeuWhatsapp(String numero) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final usuario = _usuario;
    if (usuario == null || !usuario.ehBarbeiro) {
      throw const RepositoryException(
        'Só barbeiros podem cadastrar o WhatsApp de avisos.',
      );
    }
    final normalizado = normalizarWhatsapp(numero);
    if (normalizado == null) {
      throw const RepositoryException(
        'WhatsApp inválido. Informe o DDD e o número.',
      );
    }
    if (normalizado.isEmpty) {
      _whatsappDaConta.remove(usuario.id);
      return null;
    }
    _whatsappDaConta[usuario.id] = normalizado;
    return normalizado;
  }
}
