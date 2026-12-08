import 'dart:typed_data';

/// Foto escolhida na galeria, ainda não enviada para a nuvem.
class FotoUpload {
  final Uint8List bytes;
  final String nome;

  const FotoUpload({required this.bytes, required this.nome});

  /// Extensão aceita pelo bucket (jpg, png ou webp). Se não der para saber, jpg.
  String get extensao {
    final ponto = nome.lastIndexOf('.');
    final ext = ponto == -1 ? '' : nome.substring(ponto + 1).toLowerCase();
    return switch (ext) {
      'png' => 'png',
      'webp' => 'webp',
      _ => 'jpg',
    };
  }

  String get contentType => switch (extensao) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}
