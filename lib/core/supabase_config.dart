/// Dados do projeto Supabase, passados na hora de rodar:
/// `flutter run --dart-define-from-file=supabase.json`
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

/// Chave "publishable" (pública). NUNCA coloque a chave "secret" no app.
const String supabaseChave = String.fromEnvironment('SUPABASE_KEY');

/// Sem os dados acima o app roda em modo demonstração (nada é salvo).
const bool supabaseConfigurado = supabaseUrl != '' && supabaseChave != '';
