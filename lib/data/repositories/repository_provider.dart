import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_config.dart';
import 'app_repository.dart';
import 'mock_app_repository.dart';
import 'supabase_app_repository.dart';

/// Instância única usada pelas telas.
final AppRepository repository = supabaseConfigurado
    ? SupabaseAppRepository(Supabase.instance.client)
    : MockAppRepository();
