import 'app_repository.dart';
import 'mock_app_repository.dart';

/// Instância única usada pelas telas.
/// Para ligar a uma API real, troque por outra implementação de [AppRepository].
final AppRepository repository = MockAppRepository();
