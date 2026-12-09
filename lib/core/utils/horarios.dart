import '../../data/models/barbearia.dart';
import '../../data/models/expediente.dart';
import '../../data/models/servico.dart';
import '../constants.dart';
import 'formatters.dart';

typedef Intervalo = ({DateTime inicio, DateTime fim});

/// Horários livres ("HH:MM") em [data], descontando os intervalos [ocupados].
List<String> calcularHorarios({
  required Barbearia barbearia,
  required Servico servico,
  required DateTime data,
  required Iterable<Intervalo> ocupados,
  Expediente? expediente,
}) {
  final dia = DateTime(data.year, data.month, data.day);
  if (!barbearia.diasAbertos.contains(dia.weekday)) return [];

  final abre = dia.add(Duration(minutes: barbearia.abreMin));
  final fecha = dia.add(Duration(minutes: barbearia.fechaMin));
  final turno = (expediente ?? expedientePadrao(barbearia))[dia.weekday];
  if (turno == null) return [];
  final turnoInicio = dia.add(Duration(minutes: turno.abreMin));
  final turnoFim = dia.add(Duration(minutes: turno.fechaMin));
  final duracao = Duration(minutes: servico.duracaoMin);
  const passo = Duration(minutes: slotMinutos);
  final agora = DateTime.now();

  final livres = <String>[];
  for (var inicio = abre;
      !inicio.add(duracao).isAfter(fecha);
      inicio = inicio.add(passo)) {
    if (!inicio.isAfter(agora)) continue;
    final fim = inicio.add(duracao);
    if (inicio.isBefore(turnoInicio) || fim.isAfter(turnoFim)) continue;
    final conflito = ocupados.any(
      (o) => inicio.isBefore(o.fim) && fim.isAfter(o.inicio),
    );
    if (!conflito) livres.add(formatarHora(inicio));
  }
  return livres;
}
