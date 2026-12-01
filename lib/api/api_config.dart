/// Configuração central das conexões à API.
/// Novos endpoints e serviços devem usar estas constantes.
class ApiConfig {
  ApiConfig._();

  /// URL base do servidor (sem trailing slash), definida no build:
  /// --dart-define=API_BASE_URL
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');

  /// Prefixo da API REST (ex.: /api/v1), configurável no build.
  static const String apiPath = String.fromEnvironment('API_PATH', defaultValue: '/api/v1');

  /// URL base para chamadas à API (baseUrl + apiPath).
  static String get apiBaseUrl => '$baseUrl$apiPath';

  /// Falha cedo se o build não informou a URL da API.
  static void validate() {
    if (baseUrl.isEmpty) {
      throw StateError(
        'API_BASE_URL não definida. Compile com '
        '--dart-define=API_BASE_URL (ou --dart-define-from-file).',
      );
    }
  }
}
