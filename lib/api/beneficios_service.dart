import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Resultado de atualização de um benefício.
class BeneficioOpResult {
  final bool success;
  final String? errorMessage;

  BeneficioOpResult({required this.success, this.errorMessage});
}

/// Serviço para a API de benefícios.
/// GET /estabelecimentos/{id}/beneficios — lista. PATCH /beneficios/{id} — atualizar.
class BeneficiosService {
  BeneficiosService(this._preferencesService);

  final PreferencesService _preferencesService;

  /// Lista benefícios do estabelecimento. GET /api/v1/estabelecimentos/{id}/beneficios.
  /// Retorna null em caso de erro ou sem token.
  Future<List<Map<String, dynamic>>?> listarBeneficiosDoEstabelecimento(int estabelecimentoId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/beneficios');
    if (kDebugMode) debugPrint('[API Benefícios] GET $uri');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Benefícios] listar status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return null;
      }
      if (response.statusCode != 200) return null;
      if (response.body.isEmpty) return [];
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return [];
      final raw = decoded['beneficios'];
      if (raw is! List) return [];
      return raw
          .where((e) => e is Map<String, dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[API Benefícios] listar ERRO: $e');
      return null;
    }
  }

  /// Cria um benefício. POST /api/v1/estabelecimentos/{id}/beneficios. Requer JWT.
  /// Apenas o utilizador associado ao estabelecimento pode criar.
  /// Retorna sucesso e opcionalmente o benefício criado no result.
  Future<BeneficioOpResult> criarBeneficio(int estabelecimentoId, Map<String, dynamic> body) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return BeneficioOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/beneficios');
    if (kDebugMode) debugPrint('[API Benefícios] POST $uri — body: $body');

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
        debugPrint('[API Benefícios] POST status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 201) return BeneficioOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return BeneficioOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível criar o benefício.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para criar benefício neste estabelecimento.';
      if (response.statusCode == 404) message = 'Estabelecimento não encontrado.';
      return BeneficioOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Benefícios] POST ERRO: $e');
      return BeneficioOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Atualiza um benefício. PATCH /api/v1/beneficios/{id}. Requer JWT.
  Future<BeneficioOpResult> atualizarBeneficio(int id, Map<String, dynamic> body) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return BeneficioOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/beneficios/$id');
    if (kDebugMode) debugPrint('[API Benefícios] PATCH $uri — body: $body');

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
        debugPrint('[API Benefícios] PATCH status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200) return BeneficioOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return BeneficioOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível atualizar o benefício.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para alterar este benefício.';
      if (response.statusCode == 404) message = 'Benefício não encontrado.';
      return BeneficioOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Benefícios] PATCH ERRO: $e');
      return BeneficioOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Elimina um benefício. DELETE /api/v1/beneficios/{id}. Requer JWT.
  Future<BeneficioOpResult> eliminarBeneficio(int id) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return BeneficioOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/beneficios/$id');
    if (kDebugMode) debugPrint('[API Benefícios] DELETE $uri');

    try {
      final response = await http.delete(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Benefícios] DELETE status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200 || response.statusCode == 204) return BeneficioOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return BeneficioOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível eliminar o benefício.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para eliminar este benefício.';
      if (response.statusCode == 404) message = 'Benefício não encontrado.';
      return BeneficioOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Benefícios] DELETE ERRO: $e');
      return BeneficioOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }
}
