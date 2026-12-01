import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:http/http.dart' as http;

/// Modelo de uma categoria devolvida pela API.
class CategoriaItem {
  final int id;
  final String nome;
  final String? slug;
  final String? tipo;

  const CategoriaItem({
    required this.id,
    required this.nome,
    this.slug,
    this.tipo,
  });

  factory CategoriaItem.fromJson(Map<String, dynamic> json) {
    return CategoriaItem(
      id: (json['id'] as num).toInt(),
      nome: json['nome'] as String? ?? '',
      slug: json['slug'] as String?,
      tipo: json['tipo'] as String?,
    );
  }
}

/// Resultado da chamada à API de categorias.
class CategoriasResult {
  final bool success;
  final List<CategoriaItem> categorias;
  final String? errorMessage;

  const CategoriasResult({
    required this.success,
    this.categorias = const [],
    this.errorMessage,
  });
}

/// Serviço para obter categorias de estabelecimento via API.
class CategoriasService {
  final PreferencesService? _preferencesService;

  CategoriasService([this._preferencesService]);

  /// Lista categorias. Requer [token] JWT (ex.: do login).
  /// [tipo]: "estabelecimento" | "ponto_interesse" | "ambos" (ou null/omitido = todos).
  /// Em cada chamada imprime no console o que foi enviado e a resposta.
  Future<List<Map<String, dynamic>>> listarCategorias(
    String? token, {
    String tipo = 'estabelecimento',
  }) async {
    if (token == null || token.isEmpty) {
      // ignore: avoid_print
      print('[Categorias API] Token vazio — abortando request para evitar 401');
      return [];
    }
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/categorias');
    final body = jsonEncode({'tipo': tipo});
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    // ignore: avoid_print
    print('[Categorias API] POST $uri');
    // ignore: avoid_print
    print('[Categorias API] Headers: $headers');
    // ignore: avoid_print
    print('[Categorias API] Body: $body');

    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: body,
      );

      // ignore: avoid_print
      print('[Categorias API] Status: ${response.statusCode}');
      // ignore: avoid_print
      print('[Categorias API] Response: ${response.body}');

      if (response.statusCode != 200) {
        // ignore: avoid_print
        print(
            '[Categorias API] Erro: ${response.reasonPhrase ?? response.statusCode}');
        return [];
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];
      final categorias = decoded['categorias'];
      if (categorias is! List) return [];
      return categorias
          .map((e) => e is Map<String, dynamic> ? e : <String, dynamic>{})
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('[Categorias API] Exceção: $e');
      return [];
    }
  }

  /// Obtém categorias do tipo "estabelecimento" (POST /api/v1/categorias).
  /// Requer token de autenticação.
  Future<CategoriasResult> getCategoriasEstabelecimento() async {
    final prefs = _preferencesService;
    if (prefs == null) {
      return const CategoriasResult(
        success: false,
        errorMessage: 'PreferencesService não configurado.',
      );
    }

    await prefs.init();
    final token = await prefs.getToken();
    final isLoggedIn = await prefs.getIsLoggedIn();
    final extraMeta = {
      'isLoggedIn': isLoggedIn,
      'tokenLength': token?.length ?? 0,
      'tokenSuffix': (token != null && token.length > 12)
          ? token.substring(token.length - 12)
          : '',
    };
    if (token == null || token.isEmpty) {
      _logCategoriasError(
        title: 'Categorias API (token ausente)',
        requestMeta: {
          'url': '${ApiConfig.apiBaseUrl}/categorias',
          'method': 'POST',
          'hasAuth': false,
          'body': {'tipo': 'estabelecimento'},
          ...extraMeta,
        },
      );
      return const CategoriasResult(
        success: false,
        errorMessage: 'Sessão inválida. Faça login novamente.',
      );
    }
    final result = await _fetchCategorias(token, extraMeta: extraMeta);
    return result;
  }

  Future<CategoriasResult> _fetchCategorias(
    String? token, {
    Map<String, dynamic>? extraMeta,
  }) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/categorias');
    final tokenTrimmed = (token ?? '').trim();
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $tokenTrimmed',
    };
    final requestMeta = {
      'url': uri.toString(),
      'method': 'POST',
      'hasAuth': true,
      'body': {'tipo': 'estabelecimento'},
      if (extraMeta != null) ...extraMeta,
    };
    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: jsonEncode({'tipo': 'estabelecimento'}),
      );

      if (response.statusCode != 200) {
        String? apiMessage;
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            apiMessage = decoded['message'] as String?;
          }
        } catch (_) {}
        _logCategoriasError(
          title: 'Categorias API (erro de status)',
          requestMeta: requestMeta,
          statusCode: response.statusCode,
          responseBody: response.body,
        );
        final prefsForClear = _preferencesService;
        if (response.statusCode == 401 && prefsForClear != null) {
          await prefsForClear.clearSession();
          SessionHelper.navigateToLogin();
        }
        return CategoriasResult(
          success: false,
          errorMessage: response.statusCode == 401
              ? (apiMessage ?? 'Sessão expirada. Faça login novamente.')
              : (apiMessage ??
                  'Erro ao carregar categorias (${response.statusCode})'),
        );
      }

      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        return const CategoriasResult(
          success: false,
          errorMessage: 'Resposta inválida da API',
        );
      }

      final list = body['categorias'];
      if (list is! List) {
        return const CategoriasResult(
          success: false,
          errorMessage: 'Resposta inválida da API',
        );
      }

      final categorias = <CategoriaItem>[];
      for (final e in list) {
        if (e is Map<String, dynamic>) {
          categorias.add(CategoriaItem.fromJson(e));
        }
      }

      return CategoriasResult(success: true, categorias: categorias);
    } catch (e) {
      _logCategoriasError(
        title: 'Categorias API (exceção)',
        requestMeta: requestMeta,
        exception: e,
      );
      return CategoriasResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  void _logCategoriasError({
    required String title,
    required Map<String, dynamic> requestMeta,
    int? statusCode,
    String? responseBody,
    Object? exception,
  }) {
    // ignore: avoid_print
    print('┌────────────────────────────────────────');
    // ignore: avoid_print
    print('│ $title');
    // ignore: avoid_print
    print('│ url: ${requestMeta['url']}');
    // ignore: avoid_print
    print('│ method: ${requestMeta['method']}');
    // ignore: avoid_print
    print('│ hasAuth: ${requestMeta['hasAuth']}');
    // ignore: avoid_print
    print('│ body: ${jsonEncode(requestMeta['body'])}');
    if (statusCode != null) {
      // ignore: avoid_print
      print('│ status: $statusCode');
    }
    if (responseBody != null && responseBody.isNotEmpty) {
      // ignore: avoid_print
      print('│ response: ${_truncate(responseBody)}');
    }
    if (exception != null) {
      // ignore: avoid_print
      print('│ exception: $exception');
    }
    // ignore: avoid_print
    print('└────────────────────────────────────────');
  }

  String _truncate(String value, {int max = 800}) {
    if (value.length <= max) return value;
    return '${value.substring(0, max)}…';
  }
}
