import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Resultado de operação em cartão fidelidade (incrementar / reiniciar).
class CartaoFidelidadeOpResult {
  final bool success;
  final String? errorMessage;

  CartaoFidelidadeOpResult({required this.success, this.errorMessage});
}

/// Serviço para a API de cartões de fidelidade (vista gerente).
/// Endpoints esperados:
/// - GET /estabelecimentos/{id}/cartoes-fidelidade — listar
/// - POST /cartoes-fidelidade/{id}/incrementar — +1 carimbo
/// - POST /cartoes-fidelidade/{id}/reiniciar — reiniciar cartão expirado
class CartoesFidelidadeService {
  CartoesFidelidadeService(this._preferencesService);

  final PreferencesService _preferencesService;

  /// Lista cartões de fidelidade do estabelecimento.
  /// GET /api/v1/estabelecimentos/{estabelecimentoId}/cartoes-fidelidade
  /// Query params opcionais: status (aberto|concluido|expirado)
  /// A API deve devolver array de cartões com campos para o card (id, progresso, nomeCliente, etc.)
  Future<List<Map<String, dynamic>>?> listarCartoes(
    int estabelecimentoId, {
    String? status,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    var uri = Uri.parse(
      '${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/cartoes-fidelidade',
    );
    if (status != null && status.isNotEmpty) {
      uri = uri.replace(queryParameters: {'status': status});
    }
    if (kDebugMode) debugPrint('[API Cartões Fidelidade] GET $uri');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Cartões Fidelidade] listar status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200) return null;
      if (response.body.isEmpty) return [];
      final decoded = jsonDecode(response.body);
      final raw = decoded is Map ? decoded['cartoes'] ?? decoded['data'] ?? decoded['items'] : decoded;
      if (raw is! List) return [];
      return raw
          .where((e) => e is Map<String, dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[API Cartões Fidelidade] listar ERRO: $e');
      return null;
    }
  }

  /// Incrementa um carimbo no cartão. POST /api/v1/cartoes-fidelidade/{cartaoId}/incrementar
  Future<CartaoFidelidadeOpResult> incrementar(int cartaoId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return CartaoFidelidadeOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/cartoes-fidelidade/$cartaoId/incrementar');
    if (kDebugMode) debugPrint('[API Cartões Fidelidade] POST $uri');

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({}),
      );
      if (kDebugMode) {
        debugPrint('[API Cartões Fidelidade] incrementar status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200 || response.statusCode == 204) {
        return CartaoFidelidadeOpResult(success: true);
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return CartaoFidelidadeOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível registar o carimbo.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para esta ação.';
      if (response.statusCode == 404) message = 'Cartão não encontrado.';
      return CartaoFidelidadeOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Cartões Fidelidade] incrementar ERRO: $e');
      return CartaoFidelidadeOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Reinicia um cartão expirado. POST /api/v1/cartoes-fidelidade/{cartaoId}/reiniciar
  Future<CartaoFidelidadeOpResult> reiniciar(int cartaoId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return CartaoFidelidadeOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/cartoes-fidelidade/$cartaoId/reiniciar');
    if (kDebugMode) debugPrint('[API Cartões Fidelidade] POST $uri');

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({}),
      );
      if (kDebugMode) {
        debugPrint('[API Cartões Fidelidade] reiniciar status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200 || response.statusCode == 204) {
        return CartaoFidelidadeOpResult(success: true);
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return CartaoFidelidadeOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível reiniciar o cartão.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para esta ação.';
      if (response.statusCode == 404) message = 'Cartão não encontrado.';
      return CartaoFidelidadeOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Cartões Fidelidade] reiniciar ERRO: $e');
      return CartaoFidelidadeOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }
}
