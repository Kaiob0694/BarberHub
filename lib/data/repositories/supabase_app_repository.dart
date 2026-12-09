import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/horarios.dart';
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

/// Implementação na nuvem. As regras de acesso ficam no banco
/// (supabase/schema.sql).
class SupabaseAppRepository extends AppRepository {
  SupabaseAppRepository(this._db);

  final SupabaseClient _db;
  Usuario? _usuario;
  int? _barbeiroId;
  RealtimeChannel? _canal;

  static const String _selectBarbearia =
      '*, servicos(*), barbeiros(id, nome, foto_url)';
  static const String _selectAgendamento =
      '*, barbearias($_selectBarbearia), barbeiros(id, nome, foto_url)';

  // ---------- Autenticação ----------
  @override
  Usuario? get usuarioAtual => _usuario;

  /// Mantém a pessoa logada depois de fechar o app.
  Future<void> restaurarSessao() async {
    if (_db.auth.currentUser == null) return;
    try {
      await _carregarUsuario();
    } catch (_) {
      _usuario = null; // sem internet ou sessão vencida: mostra o login
    }
  }

  Future<Usuario> _carregarUsuario() async {
    final conta = _db.auth.currentUser!;
    _barbeiroId = await _db.rpc('meu_barbeiro_id') as int?;
    int? barbeariaRecepcaoId;
    try {
      barbeariaRecepcaoId = await _db.rpc<int?>('minha_barbearia_recepcao');
    } on PostgrestException catch (e) {
      // Clientes e barbeiros continuam entrando antes de instalar a migração.
      if (e.code != 'PGRST202' && e.code != '42883') rethrow;
    }
    final dados = conta.userMetadata ?? {};
    final usuario = Usuario(
      id: conta.id,
      nome: (dados['nome'] as String?) ?? conta.email ?? '',
      email: conta.email ?? '',
      telefone: dados['telefone'] as String?,
      ehBarbeiro: _barbeiroId != null,
      barbeariaRecepcaoId: barbeariaRecepcaoId,
    );
    _usuario = usuario;
    _ouvirMudancas();
    notifyListeners();
    return usuario;
  }

  /// Atualiza a agenda e a central de notificações em tempo real.
  void _ouvirMudancas() {
    if (_canal != null) return;
    _canal = _db
        .channel('agendamentos')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'agendamentos',
          callback: (_) => notifyListeners(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'avisos_agendamentos_lidos',
          callback: (_) => notifyListeners(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'avisos_cliente',
          callback: (_) => notifyListeners(),
        )
        .subscribe();
  }

  /// Transforma qualquer falha em uma mensagem para o usuário.
  Future<T> _tentar<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on RepositoryException {
      rethrow;
    } on AuthException catch (e) {
      throw RepositoryException(switch (e.code) {
        'invalid_credentials' => 'E-mail ou senha incorretos.',
        'email_not_confirmed' => 'Confirme seu e-mail antes de entrar.',
        'user_already_exists' => 'Este e-mail já está cadastrado.',
        _ => 'Não foi possível autenticar: ${e.message}',
      });
    } on StorageException catch (_) {
      throw const RepositoryException(
        'Não foi possível enviar a foto. Use JPG, PNG ou WebP de até 5 MB.',
      );
    } on PostgrestException catch (e) {
      // P0001 = mensagens que nós mesmos escrevemos nas funções do banco.
      throw RepositoryException(
        e.code == 'P0001' ? e.message : 'Erro no servidor. Tente novamente.',
      );
    } catch (_) {
      throw const RepositoryException('Sem conexão. Verifique sua internet.');
    }
  }

  @override
  Future<Usuario> entrar(String email, String senha) => _tentar(() async {
        await _db.auth.signInWithPassword(
          email: email.trim().toLowerCase(),
          password: senha,
        );
        return _carregarUsuario();
      });

  @override
  Future<Usuario> cadastrar({
    required String nome,
    required String email,
    String? telefone,
    required String senha,
  }) =>
      _tentar(() async {
        final resposta = await _db.auth.signUp(
          email: email.trim().toLowerCase(),
          password: senha,
          data: {'nome': nome.trim(), 'telefone': telefone?.trim() ?? ''},
        );
        if (resposta.session == null) {
          throw const RepositoryException(
            'Enviamos um link para o seu e-mail. Confirme e depois entre.',
          );
        }
        return _carregarUsuario();
      });

  @override
  void sair() {
    final canal = _canal;
    if (canal != null) unawaited(_db.removeChannel(canal));
    _canal = null;
    _usuario = null;
    _barbeiroId = null;
    unawaited(_db.auth.signOut());
    notifyListeners();
  }

  // ---------- Barbearias ----------
  @override
  Future<List<Barbearia>> listarBarbearias({String busca = ''}) =>
      _tentar(() async {
        final linhas = await _db
            .from('barbearias')
            .select(_selectBarbearia)
            .order('nome', ascending: true);
        final termo = busca.trim().toLowerCase();
        return linhas
            .map(_barbearia)
            .where(
              (b) =>
                  termo.isEmpty ||
                  b.nome.toLowerCase().contains(termo) ||
                  b.cidade.toLowerCase().contains(termo) ||
                  b.endereco.toLowerCase().contains(termo),
            )
            .toList();
      });

  static const String _bucketFotos = 'barbearias';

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
  }) =>
      _tentar(() async {
        await _db.rpc(
          'cadastrar_barbearia',
          params: {
            'p_nome': nome,
            'p_endereco': endereco,
            'p_cidade': cidade,
            'p_telefone': telefone,
            'p_abre_min': abreMin,
            'p_fecha_min': fechaMin,
            'p_dias': dias.toList(),
            'p_servico': servico,
            'p_duracao_min': duracaoMin,
            'p_preco': preco,
          },
        );
        await _carregarUsuario();
        if (fotos.isEmpty) return 0;
        return _enviarFotos(fotos);
      });

  /// Envia as fotos para o Storage e grava os endereços na barbearia.
  /// Nunca lança erro: a barbearia já existe, então só devolve quantas deram certo.
  Future<int> _enviarFotos(List<FotoUpload> fotos) async {
    try {
      final barbeariaId = await _db.rpc('minha_barbearia_id') as int;
      final pasta = _db.storage.from(_bucketFotos);
      final agora = DateTime.now().millisecondsSinceEpoch;
      final urls = <String>[];
      for (var i = 0; i < fotos.length; i++) {
        final foto = fotos[i];
        final caminho = '$barbeariaId/${agora}_$i.${foto.extensao}';
        try {
          await pasta.uploadBinary(
            caminho,
            foto.bytes,
            fileOptions: FileOptions(contentType: foto.contentType),
          );
          urls.add(pasta.getPublicUrl(caminho));
        } catch (_) {
          // pula esta foto e tenta as próximas
        }
      }
      if (urls.isEmpty) return 0;
      await _db.rpc('definir_fotos_barbearia', params: {'p_urls': urls});
      return urls.length;
    } catch (_) {
      return 0;
    }
  }

  // ---------- Agenda ----------
  @override
  Future<List<String>> horariosDisponiveis({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    int? ignorarAgendamentoId,
  }) =>
      _tentar(() async {
        final linhas = await _db.rpc<List<dynamic>>(
          'horarios_ocupados',
          params: {
            'p_barbeiro_id': barbeiro.id,
            'p_dia': _dataSql(data),
            'p_ignorar_agendamento_id': ?ignorarAgendamentoId,
          },
        );
        final expedientes = await expedientesDosBarbeiros([barbeiro.id]);
        return calcularHorarios(
          barbearia: barbearia,
          servico: servico,
          data: data,
          expediente: expedientes[barbeiro.id],
          ocupados: linhas.map(
            (l) => (
              inicio: DateTime.parse(l['inicio'] as String),
              fim: DateTime.parse(l['fim'] as String),
            ),
          ),
        );
      });

  @override
  Future<Agendamento> agendar({
    required Barbearia barbearia,
    required Barbeiro barbeiro,
    required Servico servico,
    required DateTime data,
    required String hora,
  }) =>
      _tentar(() async {
        final id = await _db.rpc(
          'agendar',
          params: {
            'p_barbeiro_id': barbeiro.id,
            'p_servico_id': servico.id,
            'p_inicio': '${_dataSql(data)}T$hora:00',
          },
        ) as int;
        final linha = await _db
            .from('agendamentos')
            .select(_selectAgendamento)
            .eq('id', id)
            .single();
        notifyListeners();
        return _agendamento(linha);
      });

  @override
  Future<void> reagendar(
    Agendamento agendamento, {
    required DateTime data,
    required String hora,
  }) =>
      _tentar(() async {
        final parametros = {
          'p_id': agendamento.id,
          'p_inicio_anterior': agendamento.inicio.toIso8601String(),
          'p_novo_inicio': '${_dataSql(data)}T$hora:00',
        };
        try {
          await _db.rpc('reagendar_agendamento', params: {
            ...parametros,
            'p_barbeiro_anterior_id': agendamento.barbeiro.id,
            'p_servico_anterior_id': agendamento.servico.id,
          });
        } on PostgrestException catch (e) {
          if (e.code != 'PGRST202' && e.code != '42883') rethrow;
          await _db.rpc('reagendar_agendamento', params: parametros);
        }
        notifyListeners();
      });

  @override
  Future<List<Agendamento>> meusAgendamentos() => _tentar(() async {
        final usuario = _usuario;
        if (usuario == null) return <Agendamento>[];
        final linhas = await _db
            .from('agendamentos')
            .select(_selectAgendamento)
            .eq('cliente_id', usuario.id)
            .order('inicio', ascending: true);
        return linhas.map(_agendamento).toList();
      });

  @override
  Future<List<Agendamento>> agendaDoBarbeiro(DateTime dia) => _tentar(() async {
        final barbeiroId = _barbeiroId;
        if (barbeiroId == null) return <Agendamento>[];
        final seguinte = DateTime(dia.year, dia.month, dia.day + 1);
        final linhas = await _db
            .from('agendamentos')
            .select(_selectAgendamento)
            .eq('barbeiro_id', barbeiroId)
            .gte('inicio', _dataSql(dia))
            .lt('inicio', _dataSql(seguinte))
            .order('inicio', ascending: true);
        return linhas.map(_agendamento).toList();
      });

  @override
  Future<Map<int, int>> diasAgendados(DateTime mes) => _tentar(() async {
        final barbeiroId = _barbeiroId;
        if (barbeiroId == null) return <int, int>{};
        final linhas = await _db
            .from('agendamentos')
            .select('inicio')
            .eq('barbeiro_id', barbeiroId)
            .neq('status', 'cancelado')
            .gte('inicio', _dataSql(DateTime(mes.year, mes.month)))
            .lt('inicio', _dataSql(DateTime(mes.year, mes.month + 1)));
        final dias = <int, int>{};
        for (final l in linhas) {
          final dia = DateTime.parse(l['inicio'] as String).day;
          dias[dia] = (dias[dia] ?? 0) + 1;
        }
        return dias;
      });

  @override
  Future<void> cancelar(int agendamentoId) => _tentar(() async {
        await _db.rpc('cancelar_agendamento', params: {'p_id': agendamentoId});
        notifyListeners();
      });

  @override
  Future<void> registrarPresenca(
    int agendamentoId, {
    required bool compareceu,
  }) =>
      _tentar(() async {
        await _db.rpc(
          'registrar_presenca',
          params: {'p_id': agendamentoId, 'p_compareceu': compareceu},
        );
        notifyListeners();
      });

  // ---------- Recepção ----------
  int _unidadeDaRecepcao() {
    final id = _usuario?.barbeariaRecepcaoId;
    if (id == null) {
      throw const RepositoryException('Sua conta não tem acesso à recepção.');
    }
    return id;
  }

  @override
  Future<Barbearia> barbeariaDaRecepcao() => _tentar(() async {
    final linha = await _db.from('barbearias')
        .select(_selectBarbearia)
        .eq('id', _unidadeDaRecepcao())
        .single();
    return _barbearia(linha);
  });

  @override
  Future<List<Agendamento>> agendaDaRecepcao(DateTime dia) => _tentar(() async {
    final seguinte = DateTime(dia.year, dia.month, dia.day + 1);
    final linhas = await _db.from('agendamentos')
        .select(_selectAgendamento)
        .eq('barbearia_id', _unidadeDaRecepcao())
        .gte('inicio', _dataSql(dia))
        .lt('inicio', _dataSql(seguinte))
        .order('inicio', ascending: true);
    return linhas.map(_agendamento).toList();
  });

  @override
  Future<Map<int, Expediente>> expedientesDosBarbeiros(Iterable<int> ids) =>
      _tentar(() async {
        if (ids.isEmpty) return <int, Expediente>{};
        try {
          final linhas = await _db.from('expedientes_barbeiros')
              .select('barbeiro_id, turnos')
              .inFilter('barbeiro_id', ids.toList());
          return {
            for (final linha in linhas)
              linha['barbeiro_id'] as int: {
                for (final MapEntry(:key, :value) in
                    (linha['turnos'] as Map<String, dynamic>).entries)
                  int.parse(key): (abreMin: value[0] as int, fechaMin: value[1] as int),
              },
          };
        } on PostgrestException catch (e) {
          if (e.code != 'PGRST205' && e.code != '42P01') rethrow;
          return <int, Expediente>{};
        }
      });

  @override
  Future<ClienteRecepcao> cadastrarClienteRecepcao(String nome, String telefone) =>
      _tentar(() async {
        final linha = await _db.rpc('cadastrar_cliente_recepcao', params: {
          'p_nome': nome,
          'p_telefone': telefone,
        }).single();
        return _clienteRecepcao(linha);
      });

  @override
  Future<ClienteRecepcao?> buscarClienteRecepcao(String telefone) =>
      _tentar(() async {
        final linha = await _db.rpc('buscar_cliente_recepcao', params: {
          'p_telefone': telefone,
        }).maybeSingle();
        return linha == null ? null : _clienteRecepcao(linha);
      });

  @override
  Future<void> salvarAgendamentoRecepcao({
    required int barbeiroId,
    required int servicoId,
    required DateTime data,
    required String hora,
    String? clienteEmail,
    int? clienteRecepcaoId,
    Agendamento? original,
  }) => _tentar(() async {
    _unidadeDaRecepcao();
    if (original == null && clienteRecepcaoId != null) {
      await _db.rpc('agendar_cliente_recepcao', params: {
        'p_cliente_recepcao_id': clienteRecepcaoId,
        'p_barbeiro_id': barbeiroId,
        'p_servico_id': servicoId,
        'p_inicio': '${_dataSql(data)}T$hora:00',
      });
      notifyListeners();
      return;
    }
    await _db.rpc('salvar_agendamento_recepcao', params: {
      'p_barbeiro_id': barbeiroId,
      'p_servico_id': servicoId,
      'p_inicio': '${_dataSql(data)}T$hora:00',
      'p_cliente_email': ?clienteEmail,
      'p_agendamento_id': ?original?.id,
      'p_inicio_anterior': ?original?.inicio.toIso8601String(),
      'p_barbeiro_anterior_id': ?original?.barbeiro.id,
      'p_servico_anterior_id': ?original?.servico.id,
    });
    notifyListeners();
  });

  @override
  Future<void> salvarExpedienteBarbeiro(int barbeiroId, Expediente? turnos) =>
      _tentar(() async {
        await _db.rpc('salvar_expediente_barbeiro', params: {
          'p_barbeiro_id': barbeiroId,
          'p_turnos': turnos?.map(
            (dia, turno) => MapEntry('$dia', [turno.abreMin, turno.fechaMin]),
          ),
        });
        notifyListeners();
      });

  // ---------- Perfil do barbeiro ----------
  static const String _bucketFotoBarbeiro = 'barbeiros';

  @override
  Future<PerfilBarbeiro?> meuPerfilBarbeiro() => _tentar(() async {
        final id = _barbeiroId;
        if (id == null) return null;
        final linhaBarbeiro = await _db
            .from('barbeiros')
            .select('id, nome, foto_url, barbearia_id')
            .eq('id', id)
            .single();
        final linhaBarbearia = await _db
            .from('barbearias')
            .select(_selectBarbearia)
            .eq('id', linhaBarbeiro['barbearia_id'] as int)
            .single();
        return PerfilBarbeiro(
          barbeiro: _barbeiro(linhaBarbeiro),
          barbearia: _barbearia(linhaBarbearia),
        );
      });

  @override
  Future<void> definirMinhaFoto(FotoUpload foto) => _tentar(() async {
        final id = _barbeiroId;
        if (id == null) {
          throw const RepositoryException(
            'Só barbeiros têm foto de perfil.',
          );
        }
        final atual = await _db
            .from('barbeiros')
            .select('foto_url')
            .eq('id', id)
            .single();
        final urlAntiga = atual['foto_url'] as String?;

        // Nome novo a cada envio: evita a foto antiga ficar presa no cache.
        final pasta = _db.storage.from(_bucketFotoBarbeiro);
        final caminho =
            '$id/${DateTime.now().millisecondsSinceEpoch}.${foto.extensao}';
        await pasta.uploadBinary(
          caminho,
          foto.bytes,
          fileOptions: FileOptions(contentType: foto.contentType),
        );
        await _db.rpc(
          'definir_foto_barbeiro',
          params: {'p_url': pasta.getPublicUrl(caminho)},
        );
        // Só 1 foto por barbeiro: apaga o arquivo da anterior.
        await _apagarArquivoDaFoto(urlAntiga);
        notifyListeners();
      });

  @override
  Future<void> removerMinhaFoto() => _tentar(() async {
        final id = _barbeiroId;
        if (id == null) return;
        final atual = await _db
            .from('barbeiros')
            .select('foto_url')
            .eq('id', id)
            .single();
        await _db.rpc('definir_foto_barbeiro', params: {'p_url': null});
        await _apagarArquivoDaFoto(atual['foto_url'] as String?);
        notifyListeners();
      });

  /// Apaga do Storage o arquivo de uma foto antiga. Não lança erro: se falhar,
  /// só sobra um arquivo solto, que não aparece mais para ninguém.
  Future<void> _apagarArquivoDaFoto(String? url) async {
    if (url == null) return;
    const marcador = '/object/public/$_bucketFotoBarbeiro/';
    final inicio = url.indexOf(marcador);
    if (inicio == -1) return;
    final caminho = Uri.decodeComponent(url.substring(inicio + marcador.length));
    try {
      await _db.storage.from(_bucketFotoBarbeiro).remove([caminho]);
    } catch (_) {}
  }

  // ---------- Avisos ----------
  String _tabelaAvisos(bool doCliente) =>
      doCliente ? 'avisos_cancelamento_cliente' : 'avisos_agendamentos';

  bool _podeConsultarAvisos(bool doCliente) =>
      doCliente ? _usuario != null : _barbeiroId != null;

  @override
  Future<List<AvisoAgendamento>> listarAvisos({
    int? antesDe,
    int limite = 30,
    bool doCliente = false,
  }) => _tentar(() async {
    if (!_podeConsultarAvisos(doCliente)) return <AvisoAgendamento>[];
    var consulta = _db.from(_tabelaAvisos(doCliente)).select();
    if (antesDe != null) consulta = consulta.lt('id', antesDe);
    final linhas = await consulta.order('id', ascending: false).limit(limite);
    return linhas.map((linha) => AvisoAgendamento(
      id: linha['id'] as int,
      clienteNome: linha['cliente_nome'] as String,
      barbeiroNome: linha['barbeiro_nome'] as String?,
      barbeariaNome: linha['barbearia_nome'] as String?,
      servicoNome: linha['servico_nome'] as String,
      inicio: DateTime.parse(linha['inicio'] as String),
      criadoEm: DateTime.parse(linha['criado_em'] as String),
      status: StatusAgendamento.values.byName(linha['status'] as String),
      lido: linha['lido'] as bool,
    )).toList();
  });

  @override
  Future<bool> temAvisosNaoLidos({bool doCliente = false}) => _tentar(() async {
    if (!_podeConsultarAvisos(doCliente)) return false;
    final linhas = await _db.from(_tabelaAvisos(doCliente)).select('id')
        .eq('lido', false).limit(1);
    return linhas.isNotEmpty;
  });

  @override
  Future<void> marcarAvisoLido(
    int id, {
    bool incluirAnteriores = false,
    bool doCliente = false,
  }) => _tentar(() async {
    await _db.rpc(
      doCliente ? 'marcar_aviso_cliente_lido' : 'marcar_aviso_lido',
      params: {
        (doCliente ? 'p_aviso_id' : 'p_agendamento_id'): id,
        'p_incluir_anteriores': incluirAnteriores,
      },
    );
    notifyListeners();
  });

  @override
  Future<void> registrarDispositivo(String token, String plataforma) =>
      _tentar(() async {
        await _db.rpc(
          'registrar_dispositivo',
          params: {'p_token': token, 'p_plataforma': plataforma},
        );
      });

  @override
  Future<void> removerDispositivo(String token) => _tentar(() async {
        await _db.rpc('remover_dispositivo', params: {'p_token': token});
      });

  @override
  Future<String?> meuWhatsapp() => _tentar(() async {
        return await _db.rpc('meu_whatsapp') as String?;
      });

  @override
  Future<String?> definirMeuWhatsapp(String numero) => _tentar(() async {
        return await _db.rpc(
          'definir_meu_whatsapp',
          params: {'p_whatsapp': numero},
        ) as String?;
      });

  // ---------- Conversão das linhas do banco ----------
  static String _dataSql(DateTime d) =>
      '${d.year}-${doisDigitos(d.month)}-${doisDigitos(d.day)}';

  static Barbeiro _barbeiro(Map<String, dynamic> l) => Barbeiro(
        id: l['id'] as int,
        nome: l['nome'] as String,
        fotoUrl: l['foto_url'] as String?,
      );

  static Barbearia _barbearia(Map<String, dynamic> l) => Barbearia(
        id: l['id'] as int,
        nome: l['nome'] as String,
        descricao: l['descricao'] as String,
        endereco: l['endereco'] as String,
        cidade: l['cidade'] as String,
        telefone: l['telefone'] as String,
        abreMin: l['abre_min'] as int,
        fechaMin: l['fecha_min'] as int,
        diasAbertos: (l['dias_abertos'] as List).cast<int>().toSet(),
        servicos: [
          for (final s in l['servicos'] as List)
            Servico(
              id: s['id'] as int,
              nome: s['nome'] as String,
              duracaoMin: s['duracao_min'] as int,
              preco: (s['preco'] as num).toDouble(),
            ),
        ],
        barbeiros: [
          for (final b in l['barbeiros'] as List)
            _barbeiro(b as Map<String, dynamic>),
        ],
        fotos: ((l['fotos'] as List?) ?? const []).cast<String>(),
      );

  static ClienteRecepcao _clienteRecepcao(Map<String, dynamic> linha) =>
      ClienteRecepcao(
        id: linha['id'] as int,
        nome: linha['nome'] as String,
        telefone: linha['telefone'] as String,
      );

  static Agendamento _agendamento(Map<String, dynamic> l) {
    final inicio = DateTime.parse(l['inicio'] as String);
    final fim = DateTime.parse(l['fim'] as String);
    return Agendamento(
      id: l['id'] as int,
      usuarioId: l['cliente_id'] as String?,
      clienteRecepcaoId: l['cliente_recepcao_id'] as int?,
      clienteNome: l['cliente_nome'] as String,
      clienteTelefone: l['cliente_telefone'] as String?,
      barbearia: _barbearia(l['barbearias'] as Map<String, dynamic>),
      barbeiro: _barbeiro(l['barbeiros'] as Map<String, dynamic>),
      servico: Servico(
        id: l['servico_id'] as int,
        nome: l['servico_nome'] as String,
        duracaoMin: fim.difference(inicio).inMinutes,
        preco: (l['preco'] as num).toDouble(),
      ),
      inicio: inicio,
      criadoEm: DateTime.parse(l['criado_em'] as String),
      status: StatusAgendamento.values.byName(l['status'] as String),
    );
  }
}
