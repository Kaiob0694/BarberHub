import 'package:barber_hub/app.dart';
import 'package:barber_hub/core/theme/app_theme.dart';
import 'package:barber_hub/data/models/barbeiro.dart';
import 'package:barber_hub/data/models/foto_upload.dart';
import 'package:barber_hub/data/repositories/repository_provider.dart';
import 'package:barber_hub/presentation/state/abas.dart';
import 'package:barber_hub/presentation/widgets/avatar_barbeiro.dart';
import 'package:barber_hub/presentation/widgets/cabecalho_barbeiro.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final largura in [320.0, 1280.0]) {
    testWidgets('cabeçalho se adapta a ${largura.toInt()} px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(largura, 800);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.escuro,
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: CabecalhoBarbeiro(
                    barbeiro: const Barbeiro(
                      id: 1,
                      nome: 'Carlos Henrique de Almeida Souza',
                    ),
                    barbearia: 'Barbearia Navalha de Ouro',
                    acoes: [
                      FilledButton(
                        onPressed: () {},
                        child: const Text('Trocar foto'),
                      ),
                      TextButton(
                        onPressed: () {},
                        child: const Text('Remover foto'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final foto = tester.getRect(find.byType(AvatarBarbeiro));
      final botao =
          tester.getRect(find.widgetWithText(FilledButton, 'Trocar foto'));

      if (largura < 600) {
        expect(botao.top, greaterThan(foto.bottom));
      } else {
        expect(botao.left, greaterThan(foto.right));
        final remover = tester.getRect(find.widgetWithText(TextButton, 'Remover foto'));
        final acoes = botao.expandToInclude(remover);
        expect(acoes.center.dy, closeTo(foto.center.dy, 1));
      }
    });
  }

  testWidgets('agenda atualiza a foto depois de remover no perfil',
      (tester) async {
    abaBarbeiro.value = 0;
    addTearDown(() {
      repository.sair();
      abaBarbeiro.value = 0;
    });
    await tester.runAsync(() async {
      final arquivo = await rootBundle.load('assets/icons/app_icon.png');
      await repository.entrar('barbeiro@barbearia.com', '12345678');
      await repository.definirMinhaFoto(FotoUpload(
        bytes: arquivo.buffer
            .asUint8List(arquivo.offsetInBytes, arquivo.lengthInBytes),
        nome: 'perfil.png',
      ));
    });

    await tester.pumpWidget(const BarberApp());
    await tester.pumpAndSettle();
    final avatar = find.byType(AvatarBarbeiro);
    expect(tester.widget<AvatarBarbeiro>(avatar).barbeiro.temFoto, isTrue);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(tester.widget<AvatarBarbeiro>(avatar).barbeiro.temFoto, isTrue);
    await tester.tap(find.text('Remover foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remover'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Agenda'));
    await tester.pumpAndSettle();
    expect(tester.widget<AvatarBarbeiro>(avatar).barbeiro.temFoto, isFalse);
    expect(tester.takeException(), isNull);
  });
}
