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

/// Notificações de novo agendamento para o barbeiro (Firebase Cloud Messaging).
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
  static StreamSubscription<String>? _renovacao;
  static StreamSubscription<RemoteMessage>? _primeiroPlano;
  static StatusPush _status = StatusPush.indisponivel;

  static StatusPush get status => _status;

  /// Liga as notificações para a conta logada (chame quando o barbeiro entrar).
  static Future<StatusPush> iniciar() async {
    if (!suportado) return _status = StatusPush.indisponivel;
    if (_status == StatusPush.ativo) return _status;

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

      final fcm = FirebaseMessaging.instance;
      final permissao = await fcm.requestPermission();
      if (permissao.authorizationStatus == AuthorizationStatus.denied) {
        return _status = StatusPush.permissaoNegada;
      }

      final token = await fcm.getToken();
      if (token == null) return _status = StatusPush.erro;
      await repository.registrarDispositivo(token, 'android');
      _token = token;

      await _renovacao?.cancel();
      _renovacao = fcm.onTokenRefresh.listen((novo) async {
        try {
          await repository.registrarDispositivo(novo, 'android');
          _token = novo;
        } catch (_) {
          // sem internet agora: tenta de novo na próxima vez que o app abrir
        }
      });

      await _primeiroPlano?.cancel();
      _primeiroPlano = FirebaseMessaging.onMessage.listen(_aoReceber);

      return _status = StatusPush.ativo;
    } catch (e) {
      debugPrint('Avisos push: $e');
      return _status = StatusPush.erro;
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
    await _renovacao?.cancel();
    await _primeiroPlano?.cancel();
    _renovacao = null;
    _primeiroPlano = null;

    final token = _token;
    _token = null;
    _status = StatusPush.indisponivel;
    if (token == null) return;
    try {
      await repository.removerDispositivo(token);
    } catch (_) {
      // sem internet: o servidor também limpa aparelhos que deixam de existir
    }
  }
}
