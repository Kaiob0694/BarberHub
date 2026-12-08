/// Devolve só os dígitos, com o 55 (Brasil) na frente.
/// "" se o texto estiver vazio; null se o número for inválido.
String? normalizarWhatsapp(String texto) {
  var numero = texto.replaceAll(RegExp(r'\D'), '');
  if (numero.isEmpty) return '';
  if (numero.length == 10 || numero.length == 11) numero = '55$numero';
  return (numero.length >= 12 && numero.length <= 15) ? numero : null;
}

/// 5512999990001 -> (12) 99999-0001. Números fora do padrão aparecem com "+".
String formatarWhatsapp(String? numero) {
  if (numero == null || numero.isEmpty) return '';
  if (numero.startsWith('55') && (numero.length == 12 || numero.length == 13)) {
    final ddd = numero.substring(2, 4);
    final resto = numero.substring(4);
    final corte = resto.length - 4;
    return '($ddd) ${resto.substring(0, corte)}-${resto.substring(corte)}';
  }
  return '+$numero';
}
