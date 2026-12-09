import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/repositories/repository_provider.dart';
import 'firebase_config.dart';
import 'supabase_config.dart';

/// Como está a notificação no app neste aparelho.
enum StatusPush { indisponivel, permissaoNegada, erro, ativo }

/// Notificações de agendamento e cancelamento via Firebase Cloud Messaging.
/// O envio é feito pelo servidor (supabase/functions/avisar-barbeiro);
/// aqui o app só pede permissão, entrega o "endereço" do aparelho ao banco
/// e mostra o aviso quando o app está aberto.
class AvisosPush {
  AvisosPush._();

  /// Permite mostrar avisos de qualquer tela (ligado em app.dart).
  static final GlobalKey<ScaffoldMessengerState> mensageiro =
      GlobalKey<ScaffoldMessengerState>();

  /// Por enquanto só no Android; iPhone precisa de configuração extra da Apple.
  static bool get suportado =>
      supabaseConfigurado &&
      firebaseConfigurado &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  static String? _token;
  static int _sessao = 0;
  static Future<StatusPush>? _inicio;
  static Future<void>? _registroEmAndamento;
  static StreamSubscription<String>? _renovacao;
  static StreamSubscription<RemoteMessage>? _primeiroPlano;
  static StatusPush _status = StatusPush.indisponivel;

  static StatusPush get status => _status;

  /// Liga as notificações para a conta logada.
  static Future<StatusPush> iniciar() {
    if (!suportado) return Future.value(StatusPush.indisponivel);
    if (_status == StatusPush.ativo) return Future.value(_status);
    final emAndamento = _inicio;
    if (emAndamento != null) return emAndamento;

    final inicio = _iniciar();
    _inicio = inicio;
    return inicio.whenComplete(() {
      if (identical(_inicio, inicio)) _inicio = null;
    });
  }

  static Future<StatusPush> _iniciar() async {
    final sessao = _sessao;
    final usuarioId = repository.usuarioAtual?.id;
    if (usuarioId == null) return StatusPush.indisponivel;

    bool contaAtiva() =>
        sessao == _sessao && repository.usuarioAtual?.id == usuarioId;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: firebaseApiKey,
            appId: firebaseAppId,
            messagingSenderId: firebaseSenderId,
            projectId: firebaseProjectId,
          ),
        );
      }

      if (!contaAtiva()) return StatusPush.indisponivel;
      final fcm = FirebaseMessaging.instance;
      final permissao = await fcm.requestPermission();
      if (!contaAtiva()) return StatusPush.indisponivel;
      if (permissao.authorizationStatus == AuthorizationStatus.denied) {
        return _status = StatusPush.permissaoNegada;
      }

      final token = await fcm.getToken();
      if (!contaAtiva()) return StatusPush.indisponivel;
      if (token == null) return _status = StatusPush.erro;
      await _registrarToken(token);
      if (!contaAtiva()) return StatusPush.indisponivel;

      final renovacaoAnterior = _renovacao;
      final primeiroPlanoAnterior = _primeiroPlano;
      await renovacaoAnterior?.cancel();
      await primeiroPlanoAnterior?.cancel();
      if (!contaAtiva()) return StatusPush.indisponivel;

      _renovacao = fcm.onTokenRefresh.listen((novo) async {
        if (!contaAtiva()) return;
        try {
          await _registrarToken(novo);
        } catch (_) {
          // A próxima inicialização pode registrar o token novamente.
        }
      });

      _primeiroPlano = FirebaseMessaging.onMessage.listen(_aoReceber);

      return _status = StatusPush.ativo;
    } catch (e) {
      if (!contaAtiva()) return StatusPush.indisponivel;
      debugPrint('Avisos push: $e');
      return _status = StatusPush.erro;
    }
  }

  static Future<void> _registrarToken(String token) async {
    _token = token;
    final registro = repository.registrarDispositivo(token, 'android');
    _registroEmAndamento = registro;
    try {
      await registro;
    } finally {
      if (identical(_registroEmAndamento, registro)) _registroEmAndamento = null;
    }
  }

  /// Com o app aberto o Android não mostra a notificação sozinho:
  /// mostramos uma faixa. A agenda já se atualiza sozinha (tempo real).
  static void _aoReceber(RemoteMessage mensagem) {
    final aviso = mensagem.notification;
    if (aviso == null) return;
    final texto = [aviso.title, aviso.body]
        .whereType<String>()
        .where((t) => t.isNotEmpty)
        .join(': ');
    mensageiro.currentState?.showSnackBar(SnackBar(content: Text(texto)));
  }

  /// Desliga as notificações deste aparelho (chame antes de sair da conta,
  /// ainda logado, para o banco esquecer o aparelho).
  static Future<void> parar() async {
    _sessao++;
    _inicio = null;
    final registro = _registroEmAndamento;
    final token = _token;
    _token = null;
    _status = StatusPush.indisponivel;
    await _renovacao?.cancel();
    await _primeiroPlano?.cancel();
    _renovacao = null;
    _primeiroPlano = null;

    if (token == null) return;
    try {
      // Se o logout começou durante o registro, só remova depois que ele terminar.
      await registro;
    } catch (_) {
      // Ainda tenta remover um token registrado anteriormente.
    }
    try {
      await repository.removerDispositivo(token);
    } catch (_) {
      // O servidor também limpa aparelhos que deixam de existir.
    }
  }
}
