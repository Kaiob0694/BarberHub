import 'package:flutter/foundation.dart';

/// Aba selecionada na tela principal: 0 = Barbearias, 1 = Meus agendamentos.
final ValueNotifier<int> abaAtual = ValueNotifier<int>(0);

/// Aba selecionada na tela principal do barbeiro: 0 = Agenda, 1 = Perfil.
final ValueNotifier<int> abaBarbeiro = ValueNotifier<int>(0);
