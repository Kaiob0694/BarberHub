import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/supabase_config.dart';
import 'data/repositories/repository_provider.dart';
import 'data/repositories/supabase_app_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseConfigurado) {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseChave);
    final atual = repository;
    if (atual is SupabaseAppRepository) await atual.restaurarSessao();
  }

  runApp(const BarberApp());
}
