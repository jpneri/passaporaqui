import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Resultado de criação de post (gerir publicações).
class PostOpResult {
  final bool success;
  final String? errorMessage;
  PostOpResult({required this.success, this.errorMessage});
}

/// Resultado do toggle de like num post (API devolve liked e likes_count).
class LikePostResult {
  final bool success;
  final bool liked;
  final int likesCount;
  final String? errorMessage;
  LikePostResult({
    required this.success,
    required this.liked,
    required this.likesCount,
    this.errorMessage,
  });
}

/// Serviço para chamadas à API de estabelecimentos.
/// Ver: /doc/rotas
class EstabelecimentosService {
  EstabelecimentosService(this._preferencesService);

  final PreferencesService _preferencesService;

  /// GET /api/v1/empresa/detalhe/{id}
  /// Retorna o detalhe completo do estabelecimento. Requer JWT.
  /// Retorna null em caso de erro, sem token ou resposta inválida.
  Future<Map<String, dynamic>?> getDetalhe(int id) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/empresa/detalhe/$id');
    if (kDebugMode) {
      debugPrint('[API Estabelecimentos] getDetalhe — ENVIADO: GET ${uri.toString()}');
    }
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] getDetalhe — RECEBIDO: status=${response.statusCode}');
        debugPrint('[API Estabelecimentos] getDetalhe — RECEBIDO (JSON): ${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200) return null;
      if (response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;
      // Extrair objeto do estabelecimento se a API devolver wrapper (data/estabelecimento/empresa)
      final inner = decoded['data'] ?? decoded['estabelecimento'] ?? decoded['empresa'];
      if (inner is Map<String, dynamic>) {
        // Propagar favoritado do root para o objeto retornado (API pode devolver no root)
        final favoritado = decoded['favoritado'] ?? decoded['favorito'] ?? decoded['is_favorito'];
        if (favoritado != null) {
          inner['favoritado'] = favoritado;
        }
        return inner;
      }
      return decoded;
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] getDetalhe — ERRO: $e');
      return null;
    }
  }

  /// POST /api/v1/estabelecimentos/buscar
  /// Busca por NOME (contém o termo) ou aleatórios se nome vazio.
  /// Não requer autenticação.
  /// Resposta: { "estabelecimentos": [...] }
  Future<List<Map<String, dynamic>>> buscar({
    String nome = '',
    int limit = 20,
    int? categoriaId,
  }) async {
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/buscar');
    final body = <String, dynamic>{
      'nome': nome.trim(),
      'limit': limit.clamp(1, 100),
    };

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      final rawList = decoded is Map
          ? (decoded['estabelecimentos'] ?? decoded['data'])
          : decoded;

      if (rawList is! List) return [];

      var list = rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();

      if (categoriaId != null) {
        list = list
            .where((e) =>
                e['categoria_id'] == categoriaId ||
                e['categoria_id']?.toString() == categoriaId.toString())
            .toList();
      }
      return list;
    } catch (_) {}
    return [];
  }

  /// POST /api/v1/estabelecimentos/buscar-por-morada
  /// Busca por morada ou nome + categoria. Sem filtro por municípios (encontra indicados).
  /// Requer JWT.
  Future<List<Map<String, dynamic>>> buscarPorMorada({
    required String moradaQuery,
    required int categoriaId,
    int limit = 50,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final raw = moradaQuery.trim();
    if (raw.isEmpty) return [];
    // A API espera o termo simples (ex: "Avenida", "pizza"); ela aplica LIKE %termo% internamente
    final query = raw;

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/buscar-por-morada',
    );
    final body = <String, dynamic>{
      'morada_query': query,
      'categoria_id': categoriaId,
      'limit': limit.clamp(1, 100),
    };

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (kDebugMode) {
        final raw = decoded is Map ? (decoded['estabelecimentos'] ?? decoded['data']) : decoded;
        final count = raw is List ? raw.length : 0;
        debugPrint('[buscarPorMorada] status=${response.statusCode} morada_query="$query" categoria_id=$categoriaId → $count resultados');
      }
      final rawList = decoded is Map
          ? (decoded['estabelecimentos'] ?? decoded['data'])
          : decoded;
      if (rawList is! List) return [];

      return rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[buscarPorMorada] erro: $e');
    }
    return [];
  }

  /// POST /api/v1/estabelecimentos/mais-proximos
  /// Busca estabelecimentos mais próximos das coordenadas dadas.
  /// [restringir]: se true, só devolve estabelecimentos dentro do raio (em km).
  /// [raio_km]: raio em km quando restringir é true (default 10, máximo 500).
  /// Autenticação: público (não precisa de JWT).
  Future<List<Map<String, dynamic>>> buscarMaisProximos({
    required double latitude,
    required double longitude,
    int limit = 10,
    bool? restringir,
    num? raio_km,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/mais-proximos',
    );
    final body = <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'limit': limit.clamp(1, 50),
    };
    if (restringir == true) {
      body['restringir'] = true;
      body['raio_km'] = (raio_km ?? 10).clamp(1, 500);
    }
    final bodyJson = jsonEncode(body);

    if (kDebugMode) {
      debugPrint('[API] Rota: POST $uri');
      try {
        final pretty = const JsonEncoder.withIndent('  ').convert(jsonDecode(bodyJson));
        debugPrint('[API] JSON enviado:\n$pretty');
      } catch (_) {
        debugPrint('[API] JSON enviado:\n$bodyJson');
      }
    }

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: bodyJson,
      );

      if (kDebugMode) {
        debugPrint('[API] Resposta status: ${response.statusCode}');
        if (response.body.isNotEmpty) {
          try {
            final decoded = jsonDecode(response.body);
            final pretty = const JsonEncoder.withIndent('  ').convert(decoded);
            debugPrint('[API] JSON de retorno:\n$pretty');
          } catch (_) {
            debugPrint('[API] JSON de retorno (raw):\n${response.body}');
          }
        } else {
          debugPrint('[API] JSON de retorno: (vazio)');
        }
      }

      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];

      final rawList = decoded['estabelecimentos'];
      if (rawList is! List) return [];

      return rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// GET /api/v1/estabelecimentos/{id}/gerente
  /// Verifica se o estabelecimento tem gerente. Requer JWT.
  /// Retorna Map com tem_gerente (bool) ou null em caso de erro.
  Future<Map<String, dynamic>?> verificarGerente({
    required int estabelecimentoId,
  }) async {
    if (estabelecimentoId <= 0) return null;
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/gerente',
    );
    try {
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
        return null;
      }
      if (response.statusCode != 200) return null;
      if (response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// PATCH /api/v1/estabelecimentos/{id}/gerente
  /// Atribui o utilizador como gerente do estabelecimento. Requer JWT.
  /// Retorna o body da resposta em sucesso (200/204), null em erro.
  Future<Map<String, dynamic>?> atribuirGerente({
    required int estabelecimentoId,
    required int usuarioId,
  }) async {
    if (estabelecimentoId <= 0 || usuarioId <= 0) return null;
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/gerente',
    );
    try {
      final response = await http.patch(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'usuario_id': usuarioId}),
      );
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200 && response.statusCode != 204) {
        return null;
      }
      if (response.body.isEmpty) return <String, dynamic>{};
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } catch (_) {
      return null;
    }
  }

  /// DELETE /api/v1/estabelecimentos/{id}/gerente
  /// Revoga o gerente do estabelecimento (id_usuario = null). Só o gerente atual pode revogar-se. Requer JWT.
  /// Retorna true em 200, false em erro (400/401/403/404 ou exceção).
  Future<bool> revogarGerente({required int estabelecimentoId}) async {
    if (estabelecimentoId <= 0) return false;
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return false;

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/gerente',
    );
    try {
      final response = await http.delete(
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
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// POST /api/v1/estabelecimentos/busca_mapa_filtro
  /// Lista estabelecimentos para o mapa. Com [termo] faz busca por nome (até 50, API ignora filtros).
  /// Sem termo: por distância/filtros (5 mais próximos ou filtrados).
  /// [tipoMapa] quando 'underground' envia tipo_mapa: underground.
  /// Não requer autenticação.
  Future<List<Map<String, dynamic>>> buscaMapaFiltro({
    required double latitude,
    required double longitude,
    Map<String, dynamic>? filtros,
    String? tipoMapa,
    String? termo,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/busca_mapa_filtro',
    );
    final body = <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
    };
    final termoTrim = termo?.trim();
    if (termoTrim != null && termoTrim.isNotEmpty) {
      body['termo'] = termoTrim;
    } else {
      if (filtros != null && filtros.isNotEmpty) {
        body['filtros'] = filtros;
      }
    }
    if (tipoMapa == 'underground') {
      body['tipo_mapa'] = 'underground';
    }

    final bodyJson = jsonEncode(body);
    if (kDebugMode) {
      debugPrint('[API Estabelecimentos] buscaMapaFiltro — ENVIADO: POST ${uri.toString()}');
      debugPrint('[API Estabelecimentos] buscaMapaFiltro — ENVIADO (JSON): $bodyJson');
    }
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: bodyJson,
      );

      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] buscaMapaFiltro — RECEBIDO: status=${response.statusCode}');
        debugPrint('[API Estabelecimentos] buscaMapaFiltro — RECEBIDO (JSON): ${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return [];
      }
      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];

      final rawList = decoded['estabelecimentos'];
      if (rawList is! List) return [];

      final list = rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
      if (kDebugMode && list.isNotEmpty) {
        debugPrint('[API Estabelecimentos] buscaMapaFiltro — primeiro indicado: ${jsonEncode(list.first)}');
      }
      return list;
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] buscaMapaFiltro — ERRO: $e');
      return [];
    }
  }

  /// POST /api/v1/estabelecimentos/busca_favoritos_filtro
  /// Lista estabelecimentos favoritos do utilizador com filtros opcionais. Requer JWT.
  /// [latitude] e [longitude] opcionais: se o utilizador não tiver localização, não se enviam.
  /// [filtros] pode conter: aberto_agora, aceita_reserva, com_beneficios, pet_friendly,
  /// opcoes_veganas, opcoes_vegetarianas, opcoes_sem_glutem, opcoes_sem_lactose (bool),
  /// categoria (string, ex: "todas"), regiao (List<String>).
  /// Resposta: { "estabelecimentos": [...] }
  Future<List<Map<String, dynamic>>> buscaFavoritosFiltro({
    double? latitude,
    double? longitude,
    Map<String, dynamic>? filtros,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/busca_favoritos_filtro',
    );
    final body = <String, dynamic>{
      'filtros': filtros ??
          {
            'aberto_agora': false,
            'aceita_reserva': false,
            'com_beneficios': false,
            'pet_friendly': false,
            'opcoes_veganas': false,
            'opcoes_vegetarianas': false,
            'opcoes_sem_glutem': false,
            'opcoes_sem_lactose': false,
            'categoria': 'todas',
            'regiao': <String>[],
          },
    };
    if (latitude != null && longitude != null) {
      body['latitude'] = latitude;
      body['longitude'] = longitude;
    }

    if (kDebugMode) {
      debugPrint(
          '[API Estabelecimentos] buscaFavoritosFiltro — ENVIADO: POST ${uri.toString()}');
    }
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );

      if (kDebugMode) {
        debugPrint(
            '[API Estabelecimentos] buscaFavoritosFiltro — RECEBIDO: status=${response.statusCode}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return [];
      }
      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];

      final rawList = decoded['estabelecimentos'];
      if (rawList is! List) return [];

      return rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] buscaFavoritosFiltro — ERRO: $e');
      }
      return [];
    }
  }

  /// GET /api/v1/estabelecimentos/posts-favoritos
  /// Lista posts dos estabelecimentos favoritos do utilizador, ordenados pelos mais recentes. Requer JWT.
  /// Resposta: { "posts": [...] } ou { "posts": [], "message": "..." }
  Future<List<Map<String, dynamic>>> getPostsFavoritos() async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/posts-favoritos',
    );
    if (kDebugMode) {
      debugPrint('[Novidades Favoritos] REQUEST enviado para API:');
      debugPrint('  GET $uri');
      debugPrint('  Body enviado: (GET não tem body)');
    }
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[Novidades Favoritos] RESPOSTA recebida da API:');
        debugPrint('  Status: ${response.statusCode}');
        debugPrint('  Body: ${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return [];
      }
      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return [];

      final rawList = decoded['posts'];
      if (rawList is! List) return [];

      return rawList
          .where((e) => e is Map)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] getPostsFavoritos — ERRO: $e');
      }
      return [];
    }
  }

  /// GET /api/v1/estabelecimentos/{id}/posts
  /// Lista posts do estabelecimento (para o gerente). Requer JWT e ser dono do estabelecimento.
  /// Resposta esperada: { "posts": [...] }
  Future<List<Map<String, dynamic>>?> listarPostsDoEstabelecimento(int estabelecimentoId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts');
    if (kDebugMode) debugPrint('[API Estabelecimentos] GET $uri');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] listarPosts status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200) return null;
      if (response.body.isEmpty) return [];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return [];
      final rawList = decoded['posts'];
      if (rawList is! List) return [];
      return rawList
          .where((e) => e is Map)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] listarPosts ERRO: $e');
      return null;
    }
  }

  /// POST /api/v1/estabelecimentos/{id}/posts
  /// Cria um post do estabelecimento. Requer JWT e ser dono do estabelecimento.
  /// Body: descricao (obrigatório), tipo, categoria, hashtags, imagem_url_1..5, etc.
  Future<PostOpResult> criarPost(int estabelecimentoId, Map<String, dynamic> body) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return PostOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts');
    if (kDebugMode) debugPrint('[API Estabelecimentos] POST $uri — body: $body');
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] criarPost status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 201) return PostOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return PostOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível publicar.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para publicar neste estabelecimento.';
      if (response.statusCode == 404) message = 'Estabelecimento não encontrado.';
      return PostOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] criarPost ERRO: $e');
      return PostOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// POST /api/v1/estabelecimentos/{id}/posts/upload-image
  /// Envia uma imagem para anexar a um post. Multipart com campo "imagem".
  /// Retorna a URL da imagem em sucesso ({ "url": "..." } ou { "imagem_url": "..." }).
  /// Requer que a API implemente este endpoint (reutilizando a lógica de storage das fotos).
  Future<(String?, String?)> uploadPostImage(int estabelecimentoId, String filePath) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return (null, 'Sessão inválida. Faça login.');
    }
    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts/upload-image',
    );
    if (kDebugMode) debugPrint('[API Estabelecimentos] uploadPostImage POST $uri');
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('imagem', filePath));

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final response = http.Response(responseBody, streamedResponse.statusCode);

      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return (null, 'Sessão expirada. Faça login novamente.');
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isEmpty) return (null, 'Resposta vazia do servidor.');
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            final url = decoded['url'] ?? decoded['imagem_url'] ?? decoded['image_url'];
            final urlStr = url?.toString().trim();
            if (urlStr != null && urlStr.isNotEmpty) return (urlStr, null);
          }
        } catch (_) {}
        return (null, 'Resposta inválida: URL da imagem não encontrada.');
      }
      String msg = 'Não foi possível enviar a imagem.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) msg = err['message'].toString();
        } catch (_) {}
      }
      if (streamedResponse.statusCode == 404) msg = 'Endpoint de upload não disponível. Atualize a API.';
      return (null, msg);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] uploadPostImage ERRO: $e');
      return (null, 'Erro de ligação. Verifique a internet e tente novamente.');
    }
  }

  /// PATCH /api/v1/estabelecimentos/{id}/posts/{postId}
  /// Atualiza um post do estabelecimento. Requer JWT e ser dono do estabelecimento.
  Future<PostOpResult> atualizarPost(int estabelecimentoId, int postId, Map<String, dynamic> body) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return PostOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts/$postId');
    if (kDebugMode) debugPrint('[API Estabelecimentos] PATCH $uri — body: $body');
    try {
      final response = await http.patch(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] atualizarPost status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200) return PostOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return PostOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível atualizar a publicação.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para editar este post.';
      if (response.statusCode == 404) message = 'Publicação não encontrada.';
      return PostOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] atualizarPost ERRO: $e');
      return PostOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// DELETE /api/v1/estabelecimentos/{id}/posts/{postId}
  /// Elimina um post do estabelecimento. Requer JWT e ser dono do estabelecimento.
  Future<PostOpResult> eliminarPost(int estabelecimentoId, int postId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return PostOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts/$postId');
    if (kDebugMode) debugPrint('[API Estabelecimentos] DELETE $uri');
    try {
      final response = await http.delete(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] eliminarPost status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200 || response.statusCode == 204) return PostOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return PostOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível eliminar a publicação.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para eliminar este post.';
      if (response.statusCode == 404) message = 'Publicação não encontrada.';
      return PostOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] eliminarPost ERRO: $e');
      return PostOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// POST /api/v1/estabelecimentos/{id}/posts/{postId}/like
  /// Toggle like no post. Resposta esperada: { "liked": bool, "likes_count": int }
  Future<LikePostResult> toggleLikePost(int estabelecimentoId, int postId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return LikePostResult(
        success: false,
        liked: false,
        likesCount: 0,
        errorMessage: 'Sessão inválida. Faça login.',
      );
    }
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts/$postId/like');
    if (kDebugMode) debugPrint('[API Estabelecimentos] POST $uri (toggle like)');
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] toggleLike status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        bool liked = false;
        int likesCount = 0;
        if (response.body.isNotEmpty) {
          try {
            final json = jsonDecode(response.body);
            if (json is Map) {
              liked = json['liked'] == true;
              final c = json['likes_count'];
              likesCount = c is int ? c : int.tryParse(c?.toString() ?? '0') ?? 0;
            }
          } catch (_) {}
        }
        return LikePostResult(success: true, liked: liked, likesCount: likesCount);
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return LikePostResult(success: false, liked: false, likesCount: 0, errorMessage: 'Sessão expirada.');
      }
      String message = 'Não foi possível atualizar o like.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      return LikePostResult(success: false, liked: false, likesCount: 0, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] toggleLike ERRO: $e');
      return LikePostResult(
        success: false,
        liked: false,
        likesCount: 0,
        errorMessage: 'Erro de ligação. Verifique a internet.',
      );
    }
  }

  /// POST /api/v1/estabelecimentos/{id}/posts/{postId}/view
  /// Regista uma visualização do post (única por utilizador por post na API, Opção B).
  Future<void> registarVisualizacaoPost(int estabelecimentoId, int postId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return;
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/posts/$postId/view');
    if (kDebugMode) debugPrint('[API Estabelecimentos] POST $uri (view)');
    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode && response.statusCode >= 400) {
        debugPrint('[API Estabelecimentos] registarView status=${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] registarView ERRO: $e');
    }
  }

  /// Nome do campo multipart para cada tipo_foto (igual ao criar-completo).
  static String _campoFotoParaTipo(String tipoFoto) {
    switch (tipoFoto.toString().trim().toLowerCase()) {
      case 'principal':
        return 'foto_principal';
      case 'exterior':
        return 'foto_exterior';
      case 'interior':
        return 'foto_interior';
      case 'cardapio':
        return 'foto_cardapio';
      case 'pratos_bebidas':
        return 'foto_pratos_bebidas';
      case 'clientes':
        return 'foto_clientes';
      default:
        return 'foto_interior';
    }
  }

  /// POST /api/v1/estabelecimentos/{id}/fotos
  /// Envia fotos do estabelecimento (edição). Requer JWT e ser gerente do estabelecimento.
  /// [pendingFotos]: lista de { 'path': String, 'tipo_foto': String } (principal, exterior, interior, cardapio, pratos_bebidas, clientes).
  /// Retorna (lista de fotos com id, tipo_foto, link) em sucesso ou (null, mensagem de erro) em falha.
  Future<(List<Map<String, dynamic>>?, String?)> enviarFotos(
    int estabelecimentoId,
    List<Map<String, dynamic>> pendingFotos,
  ) async {
    if (estabelecimentoId <= 0 || pendingFotos.isEmpty) {
      return (null, 'Nenhuma foto para enviar.');
    }
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return (null, 'Sessão expirada. Faça login novamente.');
    }

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/fotos',
    );
    if (kDebugMode) {
      debugPrint('[API Estabelecimentos] enviarFotos POST $uri (${pendingFotos.length} fotos)');
    }
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';

      for (final pf in pendingFotos) {
        final path = pf['path']?.toString().trim();
        if (path == null || path.isEmpty) continue;
        final tipoFoto = pf['tipo_foto']?.toString().trim() ?? 'interior';
        final fieldName = _campoFotoParaTipo(tipoFoto);
        request.files.add(await http.MultipartFile.fromPath(fieldName, path));
      }

      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final response = http.Response(responseBody, streamedResponse.statusCode);

      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return (null, 'Sessão expirada. Faça login novamente.');
      }
      if (response.statusCode == 200) {
        List<Map<String, dynamic>> fotos = [];
        if (response.body.isNotEmpty) {
          try {
            final decoded = jsonDecode(response.body);
            if (decoded is Map<String, dynamic>) {
              final raw = decoded['fotos'] ?? decoded['estabelecimento']?['fotos'] ?? decoded['data']?['fotos'];
              if (raw is List) {
                fotos = raw
                    .where((e) => e is Map<String, dynamic>)
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList();
              }
            }
          } catch (_) {}
        }
        return (fotos, null);
      }

      String? msg;
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) {
            msg = err['message'].toString().trim();
          }
        } catch (_) {}
      }
      if (msg == null || msg.isEmpty) {
        if (response.statusCode == 403) msg = 'Sem permissão para alterar as fotos deste estabelecimento.';
        else if (response.statusCode == 404) msg = 'Estabelecimento não encontrado.';
        else msg = 'Não foi possível enviar as fotos. Tente novamente.';
      }
      return (null, msg);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Estabelecimentos] enviarFotos ERRO: $e');
      return (null, 'Erro de ligação. Verifique a internet e tente novamente.');
    }
  }

  /// GET /api/v1/estabelecimentos/sugestoes
  /// Retorna 3 grupos de 6 estabelecimentos baseados em municipios_frequentes
  /// e municipios_interesse do user_preferences. Requer JWT.
  /// Resposta: { "grupos": [ [ {...}, ... ], [ ... ], [ ... ] ] }
  /// Cada item: { "titulo"|"nome", "endereco"|"morada", "foto"|"imagem" }
  Future<List<List<Map<String, dynamic>>>> sugestoes() async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      if (kDebugMode) {
        debugPrint(
            '[EstabelecimentosService.sugestoes] Sem token JWT - não chamou API');
      }
      return [];
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/sugestoes');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (kDebugMode) {
        debugPrint('[EstabelecimentosService.sugestoes] Status: ${response.statusCode}');
        debugPrint('[EstabelecimentosService.sugestoes] Body: ${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return [];
      }
      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];

      // Suporta "grupos" direto ou dentro de "data"
      var rawGrupos = decoded['grupos'] ?? decoded['data']?['grupos'];
      if (rawGrupos == null && decoded['data'] is List) {
        rawGrupos = decoded['data'];
      }

      final grupos = <List<Map<String, dynamic>>>[];

      if (rawGrupos is List && rawGrupos.isNotEmpty) {
        for (var g in rawGrupos) {
          if (g is! List) {
            if (rawGrupos.every((e) => e is Map<String, dynamic>)) {
              final flat = rawGrupos
                  .where((e) => e is Map<String, dynamic>)
                  .map((e) => _normalizarItem(e as Map<String, dynamic>))
                  .toList();
              if (flat.length >= 6) {
                grupos.clear();
                for (var i = 0; i < 3 && i * 6 < flat.length; i++) {
                  grupos.add(flat.skip(i * 6).take(6).toList());
                }
              }
              break;
            }
            continue;
          }
          final list = g
              .where((e) => e is Map<String, dynamic>)
              .map((e) => _normalizarItem(e as Map<String, dynamic>))
              .toList();
          if (list.isNotEmpty) grupos.add(list.length >= 6 ? list.take(6).toList() : list);
        }
      }

      if (kDebugMode) {
        debugPrint('[EstabelecimentosService.sugestoes] Parseou ${grupos.length} grupos da API');
        for (var i = 0; i < grupos.length; i++) {
          debugPrint('  Grupo ${i + 1}: ${grupos[i].length} itens');
        }
      }

      // Se não há 18 itens (3 grupos de 6), complementar com aleatórios
      final faltam = 18 - grupos.fold<int>(0, (s, g) => s + g.length);
      if (faltam > 0) {
        final aleatorios = await buscar(nome: '', limit: faltam);
        final normalizados = aleatorios.map(_normalizarItem).toList();
        if (kDebugMode && normalizados.isNotEmpty) {
          debugPrint('[EstabelecimentosService.sugestoes] Complementou com ${normalizados.length} aleatórios');
        }
        var idx = 0;
        while (grupos.length < 3 && idx < normalizados.length) {
          grupos.add(normalizados.skip(idx).take(6).toList());
          idx += 6;
        }
      }

      // Garantir 3 grupos (reutilizar último grupo se ainda faltar)
      while (grupos.length < 3 && grupos.isNotEmpty) {
        grupos.add(List<Map<String, dynamic>>.from(grupos.last));
      }
      if (grupos.length > 3) grupos.length = 3;

      return grupos;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[EstabelecimentosService.sugestoes] Erro: $e');
        debugPrint(st.toString());
      }
      return [];
    }
  }

  /// Extrai o ID do estabelecimento de um mapa (para uso externo).
  static int? extrairEstabelecimentoId(Map<String, dynamic> est) {
    final rawId = est['id'] ??
        est['estabelecimento_id'] ??
        est['empresa_id'] ??
        est['estabelecimentoId'];
    if (rawId == null) return null;
    if (rawId is int && rawId > 0) return rawId;
    final parsed = int.tryParse(rawId.toString());
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  /// Normaliza item da API para formato esperado: titulo, endereco, foto, estabelecimento_id
  Map<String, dynamic> _normalizarItem(Map<String, dynamic> e) {
    final titulo = e['titulo'] ?? e['nome'] ?? '';
    final endereco = e['endereco'] ?? e['morada'] ?? '';
    final foto = e['foto_principal'] ??
        e['foto'] ??
        e['imagem'] ??
        e['foto_url'] ??
        '';
    final rawId = e['id'] ??
        e['estabelecimento_id'] ??
        e['empresa_id'] ??
        e['estabelecimentoId'];
    final estabelecimentoId = rawId is int
        ? rawId
        : (rawId != null ? int.tryParse(rawId.toString()) : null);
    return {
      ...e,
      'titulo': titulo is String ? titulo : titulo.toString(),
      'endereco': endereco is String ? endereco : endereco.toString(),
      'foto': foto is String ? foto : foto.toString(),
      if (estabelecimentoId != null && estabelecimentoId > 0)
        'estabelecimento_id': estabelecimentoId,
    };
  }

  /// POST /api/v1/estabelecimentos/favorito
  /// Marca ou desmarca estabelecimento como favorito. Requer JWT.
  /// acao: "favoritar" | "remover"
  /// Retorna o corpo da resposta em sucesso (inclui aberto_agora); null em erro.
  Future<Map<String, dynamic>?> favoritar({
    required int estabelecimentoId,
    String acao = 'favoritar',
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/favorito');
    final body = <String, dynamic>{
      'estabelecimento_id': estabelecimentoId,
      'acao': acao,
    };

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (kDebugMode) {
        debugPrint(
            '[EstabelecimentosService.favoritar] Status: ${response.statusCode}');
        debugPrint(
            '[EstabelecimentosService.favoritar] Body: ${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200 || response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (e) {
      if (kDebugMode) debugPrint('[EstabelecimentosService.favoritar] Erro: $e');
      return null;
    }
  }

  /// GET /api/v1/estabelecimentos/meus
  /// Lista estabelecimentos onde id_usuario = utilizador autenticado (JWT).
  /// Requer JWT. Retorna lista vazia em caso de erro ou sem token.
  /// Em 401 imprime error_code (token_missing / invalid_token). Se lista vazia, imprime user_id_from_token e debug da API.
  Future<List<Map<String, dynamic>>> getMeusEstabelecimentos() async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/meus');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 401) {
        if (response.body.isNotEmpty) {
          try {
            final err = jsonDecode(response.body);
            if (err is Map<String, dynamic>) {
              final errorCode = err['error_code']?.toString();
              final message = err['message']?.toString();
              debugPrint('[API estabelecimentos/meus] 401 — error_code: $errorCode, message: $message');
            }
          } catch (_) {}
        }
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return [];
      }
      if (response.statusCode != 200 || response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      final rawList = decoded is Map
          ? (decoded['estabelecimentos'] ?? decoded['data'] ?? decoded['items'])
          : decoded;
      if (rawList is! List) return [];

      final list = rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (list.isEmpty && decoded is Map<String, dynamic>) {
        final userIdFromToken = decoded['user_id_from_token'];
        final debugObj = decoded['debug'];
        debugPrint('[API estabelecimentos/meus] Lista vazia — user_id_from_token: $userIdFromToken, debug: $debugObj');
      }

      return list;
    } catch (e, st) {
      debugPrint('[API estabelecimentos/meus] Exceção: $e');
      if (kDebugMode) debugPrint(st.toString());
      return [];
    }
  }

  /// POST /api/v1/estabelecimentos/criar-completo
  /// Cria um novo estabelecimento com todos os campos.
  /// Usa sempre multipart/form-data (dados + fotos opcionais) conforme UPLOAD-FOTOS-ESTABELECIMENTO.
  /// Retorna (estabelecimento, null, null) em sucesso ou
  /// (null, mensagemErro, errosPorCampo) em falha.
  /// [errosPorCampo]: mapa campo -> mensagem (ex: {'nome': '...', 'telefone': '...'}).
  Future<(Map<String, dynamic>?, String?, Map<String, String>?)> criarCompletoWithError(
      Map<String, dynamic> body, {
    String? fotoPrincipalPath,
    List<String>? fotosInteriorPaths,
    String? fotoExteriorPath,
    String? fotoCardapioPath,
    String? fotoPratosBebidasPath,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return (null, 'Sessão expirada. Faça login novamente.', null);
    }

    final nome = (body['nome'] ?? '').toString().trim();
    final morada = (body['morada'] ?? '').toString().trim();
    if (nome.isEmpty || morada.isEmpty) {
      return (null, 'Nome e morada são obrigatórios.', null);
    }

    final uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/criar-completo',
    );
    if (kDebugMode) {
      debugPrint('[API criar-completo] body: $body');
    }
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['dados'] = jsonEncode(body);
      if (fotoPrincipalPath != null && fotoPrincipalPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto_principal',
          fotoPrincipalPath,
        ));
      }
      if (fotosInteriorPaths != null && fotosInteriorPaths.isNotEmpty) {
        final fieldName = fotosInteriorPaths.length == 1
            ? 'foto_interior'
            : 'fotos[interior][]';
        for (final p in fotosInteriorPaths) {
          if (p.isNotEmpty) {
            request.files.add(await http.MultipartFile.fromPath(fieldName, p));
          }
        }
      }
      if (fotoExteriorPath != null && fotoExteriorPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto_exterior',
          fotoExteriorPath,
        ));
      }
      if (fotoCardapioPath != null && fotoCardapioPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto_cardapio',
          fotoCardapioPath,
        ));
      }
      if (fotoPratosBebidasPath != null && fotoPratosBebidasPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto_pratos_bebidas',
          fotoPratosBebidasPath,
        ));
      }
      final streamedResponse = await request.send();
      final responseBody = await streamedResponse.stream.bytesToString();
      final response = http.Response(responseBody, streamedResponse.statusCode);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return (null, 'Sessão expirada. Faça login novamente.', null);
      }
      if (response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final rawEst = decoded['estabelecimento'] ?? decoded['data'] ?? decoded;
          if (rawEst is Map<String, dynamic>) return (rawEst, null, null);
          return (decoded, null, null);
        }
      }
      // Extrair mensagem e erros por campo da API
      String? msg;
      Map<String, String>? errosPorCampo;
      if (response.body.isNotEmpty) {
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            msg = decoded['message']?.toString().trim();
            if (msg == null || msg.isEmpty) {
              final rawMsg = decoded['error'];
              if (rawMsg is List && rawMsg.isNotEmpty) {
                msg = rawMsg.first.toString();
              } else if (rawMsg != null) {
                msg = rawMsg.toString();
              }
            }
            final errors = decoded['errors'];
            if (errors is Map) {
              errosPorCampo = {};
              for (final e in errors.entries) {
                final k = e.key?.toString();
                final v = e.value?.toString();
                if (k != null && v != null && k != '_general') {
                  errosPorCampo[k] = v;
                }
              }
              if (errosPorCampo.isEmpty) errosPorCampo = null;
            }
          }
        } catch (_) {}
      }
      if (msg == null || msg.toString().trim().isEmpty) {
        switch (response.statusCode) {
          case 400:
            msg = 'Dados inválidos. Verifique os campos preenchidos.';
            break;
          case 409:
            msg = 'Já existe um estabelecimento com este nome.';
            break;
          default:
            msg = 'O servidor não conseguiu processar. Tente novamente.';
        }
      }
      return (null, msg.toString().trim(), errosPorCampo);
    } catch (e) {
      if (kDebugMode) debugPrint('[EstabelecimentosService.criarCompleto] $e');
      return (null, 'Erro de ligação. Verifique a internet e tente novamente.', null);
    }
  }

  /// Versão simplificada: retorna estabelecimento ou null (compatível com código existente).
  Future<Map<String, dynamic>?> criarCompleto(Map<String, dynamic> body) async {
    final (est, _, _) = await criarCompletoWithError(body);
    return est;
  }

  /// POST /api/v1/estabelecimentos/adicionar
  /// Adiciona um novo estabelecimento indicado pelo utilizador autenticado.
  /// [categoriaId] opcional: ID da categoria (deve existir na tabela categorias).
  /// [indicacao] true = indicação (id_usuario fica NULL na API); false/omitido = registar "o meu" (id_usuario = JWT).
  /// Retorna o estabelecimento criado ou null em caso de erro.
  Future<Map<String, dynamic>?> adicionar({
    required String nome,
    required String morada,
    int? categoriaId,
    bool? indicacao,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final nomeTrim = nome.trim();
    final moradaTrim = morada.trim();
    if (nomeTrim.isEmpty || moradaTrim.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/adicionar');
    final body = <String, dynamic>{
      'nome': nomeTrim,
      'morada': moradaTrim,
      if (categoriaId != null) 'categoria_id': categoriaId,
      if (indicacao == true) 'indicacao': true,
    };

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final rawEst = decoded['estabelecimento'] ?? decoded['data'] ?? decoded;
          if (rawEst is Map<String, dynamic>) return rawEst;
          return decoded;
        }
      }
    } catch (_) {}
    return null;
  }

  /// PUT/PATCH /api/v1/estabelecimentos/{id}
  /// Atualiza dados do estabelecimento. Requer JWT.
  /// [body] pode conter: nome, morada, email, telefone, categoria_id, horario_* etc.
  /// Retorna true se 200/204, false em caso de erro.
  Future<bool> atualizar(int id, Map<String, dynamic> body) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] atualizar — sem token JWT');
      }
      return false;
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$id');
    if (kDebugMode) {
      debugPrint('[API Estabelecimentos] atualizar — PATCH $uri');
      debugPrint('[API Estabelecimentos] atualizar — body: $body');
    }
    try {
      final response = await http.patch(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      );
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] atualizar — status: ${response.statusCode}');
        if (response.statusCode < 200 || response.statusCode >= 300) {
          debugPrint('[API Estabelecimentos] atualizar — response: ${response.body}');
        }
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return false;
      }
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[API Estabelecimentos] atualizar — exceção: $e');
        debugPrint('[API Estabelecimentos] atualizar — stack: $st');
      }
      return false;
    }
  }
}
