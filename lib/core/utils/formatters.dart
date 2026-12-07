String doisDigitos(int n) => n.toString().padLeft(2, '0');

String formatarPreco(double valor) {
  final partes = valor.toStringAsFixed(2).split('.');
  final inteiro = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'R\$ $inteiro,${partes[1]}';
}

String formatarHora(DateTime d) => '${doisDigitos(d.hour)}:${doisDigitos(d.minute)}';

/// Minutos desde 00:00 -> "HH:MM"
String formatarMinutos(int minutos) =>
    '${doisDigitos(minutos ~/ 60)}:${doisDigitos(minutos % 60)}';

String formatarData(DateTime d) =>
    '${doisDigitos(d.day)}/${doisDigitos(d.month)}/${d.year}';

String formatarDiaMes(DateTime d) => '${doisDigitos(d.day)}/${doisDigitos(d.month)}';

const List<String> _diasSemana = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

/// [weekday] segue o padrão do Dart: 1 = segunda ... 7 = domingo.
String nomeDiaSemana(int weekday) => _diasSemana[weekday - 1];
