/// Configuração central das conexões à API e serviços externos.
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

  /// URL base dos jogos (servidos pelo painel Motoristas), definida no build:
  /// --dart-define=GAME_BASE_URL=https://motoristas.exemplo.pt
  /// Se vazia, os jogos não são apresentados.
  static const String gameBaseUrl = String.fromEnvironment('GAME_BASE_URL');

  /// Serviço de geocoding (Nominatim ou equivalente da TML).
  static const String nominatimUrl = String.fromEnvironment(
    'NOMINATIM_URL',
    defaultValue: 'https://nominatim.openstreetmap.org',
  );

  /// Modelo de tiles do mapa (claro).
  static const String tileUrl = String.fromEnvironment(
    'TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Modelo de tiles do mapa (tema escuro).
  static const String tileDarkUrl = String.fromEnvironment(
    'TILE_DARK_URL',
    defaultValue: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
  );

  /// Identificador enviado aos serviços de mapa (User-Agent / package).
  static const String userAgentPackage = String.fromEnvironment(
    'USER_AGENT_PACKAGE',
    defaultValue: 'pt.carris.passaporaqui',
  );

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
