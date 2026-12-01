import 'package:carris_passageiro/services/preferences_service.dart';

/// Referência global ao PreferencesService da app e callback para navegar ao login
/// quando a sessão expira (401 / token inválido). Inicializado em main().
class SessionHelper {
  static PreferencesService? preferencesService;

  /// Chamado quando qualquer API devolve 401. Limpa a sessão e redireciona para o login.
  static void Function()? onSessionExpired;

  /// Deve ser chamado por serviços após clearSession() em resposta a 401.
  static void navigateToLogin() {
    onSessionExpired?.call();
  }
}
