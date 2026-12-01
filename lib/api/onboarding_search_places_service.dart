import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

const String _openMapsBaseUrl = 'https://nominatim.openstreetmap.org/search';

/// Serviço para buscar estabelecimentos no onboarding.
/// Doc: /doc/rotas
///
/// POST /api/v1/onboarding/search-places
/// Body: categoria_id (obrigatório), morada_query (opcional)
/// Filtra por municípios das preferências do utilizador. Requer JWT.
class OnboardingSearchPlacesService {
  final PreferencesService _preferencesService;

  OnboardingSearchPlacesService(this._preferencesService);

  /// Busca estabelecimentos por categoria e termo (morada/nome).
  /// morada_query pode ser vazio — a API aceita (opcional).
  Future<List<Map<String, dynamic>>> buscarEstabelecimentos({
    required int categoriaId,
    String moradaQuery = '',
    int limit = 30,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final query = moradaQuery.trim();
    if (query.isEmpty) return [];

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/onboarding/search-places');
    final body = <String, dynamic>{
      'categoria_id': categoriaId,
      'morada_query': moradaQuery.trim(),
      if (limit > 0) 'limit': limit,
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

      // ignore: avoid_print
      print('[search-places] status=${response.statusCode} query="$moradaQuery"');

      if (response.statusCode != 200) return [];
      if (response.body.isEmpty) return [];

      final decoded = jsonDecode(response.body);
      List<dynamic>? rawList;
      if (decoded is List) {
        rawList = decoded;
      } else if (decoded is Map<String, dynamic>) {
        rawList = decoded['estabelecimentos'] ??
            decoded['locais'] ??
            decoded['places'] ??
            decoded['data'] ??
            decoded['results'] ??
            decoded['items'];
      }
      if (rawList is! List) return [];
      return rawList
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .toList();
    } catch (e) {
      // ignore: avoid_print
      print('[search-places] erro: $e');
    }
    return [];
  }

  /// Sugestões via OpenMaps (Nominatim) — qualquer endereço em Portugal.
  Future<List<Map<String, dynamic>>> buscarSugestoesOpenMaps({
    required String moradaQuery,
    int limit = 20,
  }) async {
    final query = moradaQuery.trim();
    if (query.isEmpty) return [];
    final uri = Uri.parse(_openMapsBaseUrl).replace(queryParameters: {
      'q': query,
      'format': 'jsonv2',
      'addressdetails': '1',
      'countrycodes': 'pt',
      'limit': limit.toString(),
    });
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'User-Agent': 'passaporaqui-app',
        },
      );
      if (response.statusCode != 200) return [];
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return [];
      return decoded
          .where((e) => e is Map<String, dynamic>)
          .map((e) => e as Map<String, dynamic>)
          .where((e) {
            // Garantir que o resultado é em Portugal (countrycodes já restringe, este é reforço)
            final addr = e['address'];
            if (addr is! Map) return true;
            final cc = (addr['country_code'] ?? addr['country'] ?? '')
                .toString()
                .toLowerCase();
            return cc == 'pt' || cc == 'portugal';
          })
          .map((e) {
        final display = e['display_name']?.toString() ?? '';
        final name = e['name']?.toString() ?? '';
        return <String, dynamic>{
          'id': null,
          'nome': name.isNotEmpty ? name : display,
          'morada': display,
          'display_name': display,
          'latitude': e['lat'],
          'longitude': e['lon'],
          'eh_endereco_openmaps': true,
        };
      }).toList();
    } catch (_) {}
    return [];
  }
}
