/// Dados do projeto Firebase (só usados para as notificações no app), passados
/// na hora de rodar:
/// `flutter run --dart-define-from-file=supabase.json --dart-define-from-file=firebase_app.json`
/// Veja o passo a passo em CONFIGURAR_AVISOS.md.
const String firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
const String firebaseSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
const String firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

/// Sem os quatro dados acima o app funciona normalmente, só não recebe notificação.
const bool firebaseConfigurado = firebaseApiKey != '' &&
    firebaseAppId != '' &&
    firebaseSenderId != '' &&
    firebaseProjectId != '';
