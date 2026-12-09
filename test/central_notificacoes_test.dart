import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/pages/painel_barbeiro_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('sininho abre o histórico e guarda os avisos lidos',
      (tester) async {
    await tester.runAsync(
      () => repository.entrar('barbeiro@barbearia.com', '12345678'),
    );
    addTearDown(repository.sair);

    await tester.pumpWidget(
      const MaterialApp(home: PainelBarbeiroPage()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Notificações não lidas'));
    await tester.pumpAndSettle();
    expect(find.text('Notificações'), findsOneWidget);
    expect(find.text('João (exemplo) agendou com você'), findsOneWidget);
    expect(find.text('Cliente Demo agendou com você'), findsNWidgets(2));

    await tester.tap(find.text('João (exemplo) agendou com você'));
    await tester.pumpAndSettle();
    expect(find.text('Agendamentos do dia'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
      (await repository.listarAvisos())
          .firstWhere(
            (aviso) => aviso.clienteNome == 'João (exemplo)',
          )
          .lido,
      isTrue,
    );
    await tester.tap(find.byTooltip('Configurar push e WhatsApp'));
    await tester.pumpAndSettle();
    expect(find.text('Configurar avisos'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Marcar todas como lidas'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Notificações não lidas'), findsNothing);

    await tester.tap(find.byTooltip('Notificações'));
    await tester.pumpAndSettle();
    expect((await repository.listarAvisos()).every((a) => a.lido), isTrue);
    expect(find.text('João (exemplo) agendou com você'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
