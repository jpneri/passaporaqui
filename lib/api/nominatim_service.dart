import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:carris_passageiro/api/api_config.dart';

/// Busca endereços via Nominatim (OpenStreetMap), restringindo a Portugal.
class NominatimService {
  final String userAgent = ApiConfig.userAgentPackage;

  /// Busca endereços em Portugal. Retorna lista de resultados e imprime nos logs.
  /// [endereco]: texto livre (rua, localidade, etc.).
  Future<List<Map<String, dynamic>>> buscarEndereco(String endereco) async {
    final trimmed = endereco.trim();
    // ignore: avoid_print
    print('');
    // ignore: avoid_print
    print(' *** NOMINATIM INÍCIO *** ');
    if (trimmed.isEmpty) {
      // ignore: avoid_print
      print(' *** Endereço vazio — nada a buscar *** ');
      // ignore: avoid_print
      print(' *** NOMINATIM FIM *** ');
      // ignore: avoid_print
      print('');
      return [];
    }

    // Restringir a Portugal: countrycodes=pt
    final query = Uri.encodeComponent('$trimmed, Portugal');
    final url = Uri.parse(
      '${ApiConfig.nominatimUrl}/search?q=$query&format=json&countrycodes=pt',
    );

    // ignore: avoid_print
    print(' *** GET $url');
    // ignore: avoid_print
    print(' *** Aguardando resposta da API... *** ');

    try {
      final response = await http.get(
        url,
        headers: {
          'User-Agent': userAgent,
          'Accept-Language': 'pt',
        },
      );

      // ignore: avoid_print
      print(' *** Status: ${response.statusCode} *** ');

      if (response.statusCode != 200) {
        // ignore: avoid_print
        print(' *** Erro: ${response.reasonPhrase ?? response.statusCode} *** ');
        // ignore: avoid_print
        print(' *** NOMINATIM FIM *** ');
        // ignore: avoid_print
        print('');
        return [];
      }

      final data = json.decode(response.body);
      if (data is! List) {
        // ignore: avoid_print
        print(' *** Resposta inesperada (não é lista) *** ');
        // ignore: avoid_print
        print(' *** NOMINATIM FIM *** ');
        // ignore: avoid_print
        print('');
        return [];
      }

      final list = data
          .map((e) => e is Map<String, dynamic> ? e : <String, dynamic>{})
          .toList();

      if (list.isNotEmpty) {
        // ignore: avoid_print
        print(' *** Endereço "$trimmed" — ${list.length} resultado(s) em Portugal *** ');
        for (var i = 0; i < list.length; i++) {
          final item = list[i];
          // ignore: avoid_print
          print(' *** Resultado ${i + 1}/${list.length}: $item');
        }
        // ignore: avoid_print
        print(' *** NOMINATIM FIM (sucesso) *** ');
      } else {
        // ignore: avoid_print
        print(' *** Nenhum resultado para "$trimmed" em Portugal *** ');
        // ignore: avoid_print
        print(' *** NOMINATIM FIM *** ');
      }
      // ignore: avoid_print
      print('');
      return list;
    } catch (e) {
      // ignore: avoid_print
      print(' *** NOMINATIM Exceção: $e *** ');
      // ignore: avoid_print
      print(' *** NOMINATIM FIM *** ');
      // ignore: avoid_print
      print('');
      return [];
    }
  }
}
