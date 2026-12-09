import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/pages/home_shell.dart';
import 'package:barber_hub/presentation/state/abas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cancelamento do barbeiro aparece no sininho do cliente', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 850);
    abaAtual.value = 0;
    addTearDown(() {
      tester.view.reset();
      repository.sair();
      abaAtual.value = 0;
    });

    await tester.runAsync(() async {
      await repository.entrar('demo@barbearia.com', '12345678');
      final barbearia = (await repository.listarBarbearias()).first;
      final barbeiro = barbearia.barbeiros.first;
      final servico = barbearia.servicos.first;
      final agora = DateTime.now();
      var dia = DateTime(agora.year, agora.month, agora.day + 1);
      while (!barbearia.diasAbertos.contains(dia.weekday)) {
        dia = DateTime(dia.year, dia.month, dia.day + 1);
      }

      final peloBarbeiro = await repository.agendar(
        barbearia: barbearia,
        barbeiro: barbeiro,
        servico: servico,
        data: dia,
        hora: '15:00',
      );
      final peloCliente = await repository.agendar(
        barbearia: barbearia,
        barbeiro: barbeiro,
        servico: servico,
        data: dia,
        hora: '16:00',
      );
      await repository.cancelar(peloCliente.id);
      expect(await repository.listarAvisos(doCliente: true), isEmpty);

      await repository.entrar('barbeiro@barbearia.com', '12345678');
      await repository.cancelar(peloBarbeiro.id);
      expect(await repository.listarAvisos(doCliente: true), isEmpty);

      await repository.entrar('demo@barbearia.com', '12345678');
    });

    await tester.pumpWidget(const MaterialApp(home: HomeShell()));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Cliente'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Notificações não lidas'));
    await tester.pumpAndSettle();
    expect(find.text('Carlos cancelou seu agendamento'), findsOneWidget);
    expect(
      find.text('Corte de cabelo · Barbearia Navalha de Ouro'),
      findsOneWidget,
    );

    await tester.tap(find.text('Carlos cancelou seu agendamento'));
    await tester.pumpAndSettle();
    expect(find.text('Histórico'), findsOneWidget);
    expect(find.byTooltip('Notificações não lidas'), findsNothing);

    final aviso = (await repository.listarAvisos(doCliente: true)).single;
    expect(aviso.lido, isTrue);
    await tester.tap(find.byTooltip('Notificações'));
    await tester.pumpAndSettle();
    expect(find.text('Carlos cancelou seu agendamento'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
