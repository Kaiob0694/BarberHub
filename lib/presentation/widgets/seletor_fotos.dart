import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/foto_upload.dart';

/// Escolhe fotos na galeria, mostra as miniaturas e deixa remover.
/// A primeira foto vira a capa da barbearia.
class SeletorFotos extends StatelessWidget {
  const SeletorFotos({
    super.key,
    required this.fotos,
    required this.aoMudar,
    this.maximo = 6,
  });

  final List<FotoUpload> fotos;
  final ValueChanged<List<FotoUpload>> aoMudar;
  final int maximo;

  Future<void> _adicionar(BuildContext context) async {
    final restante = maximo - fotos.length;
    if (restante <= 0) return;
    try {
      final escolhidas = await ImagePicker().pickMultiImage(
        imageQuality: 80,
        maxWidth: 1600,
      );
      final novas = <FotoUpload>[];
      for (final x in escolhidas.take(restante)) {
        novas.add(FotoUpload(bytes: await x.readAsBytes(), nome: x.name));
      }
      if (novas.isNotEmpty) aoMudar([...fotos, ...novas]);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir a galeria.')),
      );
    }
  }

  void _remover(int i) => aoMudar([...fotos]..removeAt(i));

  @override
  Widget build(BuildContext context) {
    const lado = 96.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < fotos.length; i++)
              SizedBox(
                width: lado,
                height: lado,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(fotos[i].bytes, fit: BoxFit.cover),
                    ),
                    if (i == 0)
                      Positioned(
                        left: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.destaque,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Capa',
                            style: TextStyle(
                              color: AppColors.textoSobreDestaque,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: () => _remover(i),
                        child: const CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.black87,
                          child: Icon(Icons.close, size: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (fotos.length < maximo)
              InkWell(
                onTap: () => _adicionar(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: lado,
                  height: lado,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borda),
                    color: AppColors.superficie,
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined, color: AppColors.destaque),
                      SizedBox(height: 6),
                      Text(
                        'Adicionar',
                        style: TextStyle(color: AppColors.suave, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${fotos.length}/$maximo fotos · a primeira é a capa',
          style: const TextStyle(color: AppColors.suave, fontSize: 12),
        ),
      ],
    );
  }
}
