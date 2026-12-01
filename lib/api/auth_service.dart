import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Resposta da API ao solicitar magic link.
class MagicLinkResult {
  final bool success;
  final String message;

  const MagicLinkResult({required this.success, required this.message});
}

/// Resposta da API ao verificar token (login com sucesso).
class VerifyResult {
  final bool success;
  final String? token;
  final Map<String, dynamic>? user;
  final String message;

  const VerifyResult({
    required this.success,
    this.token,
    this.user,
    required this.message,
  });
}

/// Resultado da criação de utilizador.
class CreateUserResult {
  final bool success;
  final String message;
  /// 409 = email já existente (utilizador já existe)
  final bool emailAlreadyExists;

  const CreateUserResult({
    required this.success,
    required this.message,
    this.emailAlreadyExists = false,
  });
}

class AuthService {
  final PreferencesService _preferencesService;

  AuthService(this._preferencesService);

  /// Solicita o envio do link de acesso por e-mail (login ou após criar conta).
  /// [nome] e [email] são enviados para a API.
  Future<MagicLinkResult> requestMagicLink({
    required String nome,
    required String email,
  }) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/auth/login');
    try {
      await _preferencesService.setUserName(nome);
      await _preferencesService.setUserEmail(email);
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nome': nome.trim(), 'email': email.trim().toLowerCase()}),
      );

      final body = response.body.isNotEmpty
          ? (jsonDecode(response.body) as Map<String, dynamic>? ?? {})
          : <String, dynamic>{};
      final message = body['message'] as String? ?? _messageFromCode(response.statusCode);

      if (response.statusCode == 200) {
        return MagicLinkResult(success: true, message: message);
      }
      return MagicLinkResult(success: false, message: message);
    } catch (e) {
      return MagicLinkResult(
        success: false,
        message: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Polling: verifica se o utilizador já validou (clicou no link do e-mail).
  /// API: GET /api/v1/auth/token?email=... (doc: /doc/)
  /// 200 + { "token": "JWT" } = já validou; 403 = ainda não validou.
  Future<VerifyResult> checkValidated(String email) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/auth/token').replace(
      queryParameters: {'email': email.trim().toLowerCase()},
    );
    try {
      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json'},
      );

      Map<String, dynamic> body = <String, dynamic>{};
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          body = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
        } catch (_) {
          return VerifyResult(
            success: false,
            message: 'Resposta inválida do servidor.',
          );
        }
      }

      final message = body['message'] as String? ?? _messageFromCode(response.statusCode);

      if (response.statusCode == 200) {
        String? jwt = body['token'] as String?;
        if (jwt != null && jwt.isNotEmpty) {
          // Token guardado aqui é o mesmo usado em todo o app (favoritos, reservas, etc.)
          await _preferencesService.setToken(jwt);
          await _preferencesService.setIsLoggedIn(true);
          final userId = _userIdFromJwt(jwt);
          if (userId != null) {
            await _preferencesService.setUserId(userId);
          }
          await _preferencesService.saveUserDataFromMap(body['user'] as Map<String, dynamic>?);
          // Log para comparar com o token usado noutras APIs (ex.: categorias)
          final suffix = jwt.length > 50 ? jwt.substring(jwt.length - 50) : jwt;
          // ignore: avoid_print
          print('[Auth] Login (checkValidated): token guardado. Key: token. Últimos 50 chars: ...$suffix');
          return VerifyResult(
            success: true,
            token: jwt,
            user: null,
            message: message,
          );
        }
      }

      if (response.statusCode == 403) {
        return VerifyResult(
          success: false,
          message: 'Ainda não validou. Abra o link no e-mail e tente novamente.',
        );
      }

      return VerifyResult(
        success: false,
        message: body['message'] as String? ?? _messageFromCode(response.statusCode),
      );
    } catch (e) {
      return VerifyResult(
        success: false,
        message: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Extrai o user id do payload do JWT.
  /// Ordem: "sub", "user_id" (root), "data.user_id" (formato usado pela API).
  String? _userIdFromJwt(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final padded = payload.length % 4 == 0
          ? payload
          : payload + ('=' * (4 - payload.length % 4));
      final decoded = utf8.decode(base64Url.decode(padded));
      final map = jsonDecode(decoded) as Map<String, dynamic>?;
      if (map == null) return null;
      final sub = map['sub'];
      if (sub != null) return sub.toString();
      final userId = map['user_id'];
      if (userId != null) return userId.toString();
      final data = map['data'];
      if (data is Map<String, dynamic>) {
        final dataUserId = data['user_id'];
        if (dataUserId != null) return dataUserId.toString();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Valida o token recebido no e-mail e guarda o JWT + dados do utilizador.
  /// API: GET /api/v1/auth/verify?token=... (doc: /doc/)
  Future<VerifyResult> verifyToken(String token) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/auth/verify').replace(
      queryParameters: {'token': token},
    );
    try {
      final response = await http.get(
        uri,
        headers: {'Accept': 'application/json'},
      );

      final body = response.body.isNotEmpty
          ? (jsonDecode(response.body) as Map<String, dynamic>? ?? {})
          : <String, dynamic>{};
      final message = body['message'] as String? ?? _messageFromCode(response.statusCode);

      if (response.statusCode == 200) {
        final jwt = body['token'] as String?;
        final user = body['user'] as Map<String, dynamic>?;
        if (jwt != null && jwt.isNotEmpty) {
          // Token guardado aqui é o mesmo usado em todo o app (favoritos, reservas, etc.)
          await _preferencesService.setToken(jwt);
          await _preferencesService.setIsLoggedIn(true);
          if (user != null) {
            final id = user['id'];
            if (id != null) {
              await _preferencesService.setUserId(id.toString());
            }
          }
          await _preferencesService.saveUserDataFromMap(user);
          // Log para comparar com o token usado noutras APIs (ex.: categorias)
          final suffix = jwt.length > 50 ? jwt.substring(jwt.length - 50) : jwt;
          // ignore: avoid_print
          print('[Auth] Login (verifyToken): token guardado. Key: token. Últimos 50 chars: ...$suffix');
          return VerifyResult(success: true, token: jwt, user: user, message: message);
        }
      }
      return VerifyResult(success: false, message: message);
    } catch (e) {
      return VerifyResult(
        success: false,
        message: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Cria um novo utilizador. Retorna [CreateUserResult].
  /// Se email já existir (409), [emailAlreadyExists] fica true — pode pedir magic link na mesma.
  Future<CreateUserResult> createUser({
    required String nome,
    required String email,
  }) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/users');
    try {
      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nome': nome.trim(),
          'email': email.trim().toLowerCase(),
        }),
      );

      final body = response.body.isNotEmpty
          ? (jsonDecode(response.body) as Map<String, dynamic>? ?? {})
          : <String, dynamic>{};
      final message = body['message'] as String? ?? _messageFromCode(response.statusCode);

      if (response.statusCode == 201) {
        return CreateUserResult(success: true, message: message);
      }
      if (response.statusCode == 409) {
        return CreateUserResult(
          success: false,
          message: message,
          emailAlreadyExists: true,
        );
      }
      return CreateUserResult(success: false, message: message);
    } catch (e) {
      return const CreateUserResult(
        success: false,
        message: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  String _messageFromCode(int code) {
    switch (code) {
      case 400:
        return 'Dados inválidos.';
      case 401:
        return 'Link inválido ou expirado. Solicite um novo link.';
      case 403:
        return 'Conta inativa.';
      case 404:
        return 'E-mail não registado. Crie uma conta primeiro.';
      case 409:
        return 'E-mail já registado.';
      case 429:
        return 'Muitas tentativas. Aguarde alguns minutos e tente novamente.';
      case 500:
        return 'Erro no servidor. Tente mais tarde.';
      default:
        return 'Ocorreu um erro. Tente novamente.';
    }
  }

  /// Verifica se há token guardado (utilizador já autenticado).
  Future<bool> get isLoggedIn async {
    return _preferencesService.getIsLoggedIn();
  }

  /// Valida a sessão com a API (ex.: utilizador ainda existe). Usar no arranque do app.
  /// Retorna true se o token for válido (200), false em caso contrário.
  /// Em 401 limpa a sessão e redireciona para o login.
  Future<bool> validateSession() async {
    final raw = await _preferencesService.getToken();
    if (raw == null || raw.isEmpty) return false;
    final token = raw.trim();
    try {
      final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/dados');
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return false;
      }
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Limpa a sessão (token, userId, isLoggedIn). Use isto para logout ou após 401.
  Future<void> logout() async {
    await _preferencesService.clearSession();
  }
}
