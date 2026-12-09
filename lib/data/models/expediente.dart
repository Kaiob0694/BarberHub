import 'barbearia.dart';

typedef Turno = ({int abreMin, int fechaMin});
typedef Expediente = Map<int, Turno>;

Expediente expedientePadrao(Barbearia barbearia) => {
  for (final dia in barbearia.diasAbertos)
    dia: (abreMin: barbearia.abreMin, fechaMin: barbearia.fechaMin),
};
