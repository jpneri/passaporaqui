import 'dart:convert';

import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/session_helper.dart';
import 'package:flutter/foundation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Resultado da criação de uma reserva.
class CriarReservaResult {
  final bool success;
  final Map<String, dynamic>? reserva;
  final String? errorMessage;

  CriarReservaResult({required this.success, this.reserva, this.errorMessage});
}

/// Resultado de atualização ou cancelamento.
class ReservaOpResult {
  final bool success;
  final String? errorMessage;

  ReservaOpResult({required this.success, this.errorMessage});
}

/// Serviço para a API de reservas.
/// GET /api/v1/reservas — lista. POST — criar. PATCH — atualizar. POST .../cancelar — cancelar.
class ReservasService {
  ReservasService(this._preferencesService);

  final PreferencesService _preferencesService;

  /// Lista reservas do estabelecimento (visão gerente). GET /api/v1/estabelecimentos/{id}/reservas.
  /// Retorna lista de reservas com id, data_reserva, hora_reserva, status, nome_responsavel, etc.
  /// Retorna null em caso de erro ou sem token.
  Future<List<Map<String, dynamic>>?> listarReservasDoEstabelecimento(int estabelecimentoId) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/estabelecimentos/$estabelecimentoId/reservas');
    if (kDebugMode) debugPrint('[API Reservas] GET $uri (estabelecimento)');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Reservas] listarEstabelecimento status=${response.statusCode} body=${response.body}');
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
      final raw = decoded['reservas'];
      if (raw is! List) return [];
      return raw
          .where((e) => e is Map<String, dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] listarEstabelecimento ERRO: $e');
      return null;
    }
  }

  /// Lista reservas do utilizador. GET /api/v1/reservas com Bearer token.
  /// Retorna lista de reservas (cada uma com id, data_reserva, hora_reserva, status, estabelecimento).
  /// Retorna null em caso de erro ou sem token.
  Future<List<Map<String, dynamic>>?> listarReservas() async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/reservas');
    if (kDebugMode) debugPrint('[API Reservas] GET $uri');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (kDebugMode) {
        debugPrint('[API Reservas] listar status=${response.statusCode} body=${response.body}');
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
      final raw = decoded['reservas'];
      if (raw is! List) return [];
      return raw
          .where((e) => e is Map<String, dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] listar ERRO: $e');
      return null;
    }
  }

  /// Cria uma reserva. Envia POST /api/v1/reservas com Bearer token.
  /// [estabelecimentoId] ID do estabelecimento (int).
  /// [data] YYYY-MM-DD.
  /// [hora] ex: "12:30" ou "12:30:00".
  /// [numeroPessoas] maior que zero.
  /// Retorna [CriarReservaResult] com success true e [reserva] em caso de 201.
  Future<CriarReservaResult> criarReserva({
    required int estabelecimentoId,
    required String data,
    required String hora,
    required int numeroPessoas,
    required String nomeResponsavel,
    required String contactoResponsavel,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return CriarReservaResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/reservas');
    final body = {
      'estabelecimento_id': estabelecimentoId,
      'data': data,
      'hora': hora,
      'numero_pessoas': numeroPessoas,
      'nome_responsavel': nomeResponsavel.trim(),
      'contacto_responsavel': contactoResponsavel.trim(),
    };

    if (kDebugMode) {
      debugPrint('[API Reservas] POST $uri — body: $body');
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
        debugPrint('[API Reservas] status=${response.statusCode} body=${response.body}');
      }

      if (response.statusCode == 201) {
        if (response.body.isEmpty) {
          return CriarReservaResult(success: true, reserva: null);
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          return CriarReservaResult(success: true, reserva: null);
        }
        final reserva = decoded['reserva'];
        if (reserva is Map<String, dynamic>) {
          return CriarReservaResult(success: true, reserva: reserva);
        }
        return CriarReservaResult(success: true, reserva: null);
      }

      String message = 'Não foi possível criar a reserva. Tente novamente.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) {
            message = err['message'].toString();
          }
        } catch (_) {}
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        message = 'Sessão expirada. Faça login novamente.';
      }
      return CriarReservaResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] ERRO: $e');
      return CriarReservaResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Atualiza uma reserva. PATCH /api/v1/reservas/{id}. Requer JWT.
  Future<ReservaOpResult> atualizarReserva({
    required int id,
    required String data,
    required String hora,
    required int numeroPessoas,
    required String nomeResponsavel,
    required String contactoResponsavel,
  }) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return ReservaOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/reservas/$id');
    final body = {
      'data': data,
      'hora': hora,
      'numero_pessoas': numeroPessoas,
      'nome_responsavel': nomeResponsavel.trim(),
      'contacto_responsavel': contactoResponsavel.trim(),
    };

    if (kDebugMode) debugPrint('[API Reservas] PATCH $uri — body: $body');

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
        debugPrint('[API Reservas] PATCH status=${response.statusCode} body=${response.body}');
      }

      if (response.statusCode == 200) {
        return ReservaOpResult(success: true);
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return ReservaOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }

      String message = 'Não foi possível atualizar a reserva.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) {
            message = err['message'].toString();
          }
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para alterar esta reserva.';
      if (response.statusCode == 404) message = 'Reserva não encontrada.';
      return ReservaOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] PATCH ERRO: $e');
      return ReservaOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Confirma uma reserva (gerente). PATCH /api/v1/reservas/{id} com body { "status": "confirmado" }.
  Future<ReservaOpResult> confirmarReserva(int id) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return ReservaOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/reservas/$id');
    final body = <String, dynamic>{'status': 'confirmado'};
    if (kDebugMode) debugPrint('[API Reservas] PATCH $uri — confirmar: $body');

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
        debugPrint('[API Reservas] confirmar status=${response.statusCode} body=${response.body}');
      }
      if (response.statusCode == 200) return ReservaOpResult(success: true);
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return ReservaOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }
      String message = 'Não foi possível confirmar a reserva.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) message = err['message'].toString();
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para confirmar esta reserva.';
      if (response.statusCode == 404) message = 'Reserva não encontrada.';
      return ReservaOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] confirmar ERRO: $e');
      return ReservaOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }

  /// Cancela uma reserva. POST /api/v1/reservas/{id}/cancelar. Requer JWT.
  Future<ReservaOpResult> cancelarReserva(int id) async {
    await _preferencesService.init();
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return ReservaOpResult(success: false, errorMessage: 'Sessão inválida. Faça login.');
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/reservas/$id/cancelar');
    if (kDebugMode) debugPrint('[API Reservas] POST $uri (cancelar)');

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (kDebugMode) {
        debugPrint('[API Reservas] cancelar status=${response.statusCode} body=${response.body}');
      }

      if (response.statusCode == 200) {
        return ReservaOpResult(success: true);
      }
      if (response.statusCode == 401) {
        await _preferencesService.clearSession();
        SessionHelper.navigateToLogin();
        return ReservaOpResult(success: false, errorMessage: 'Sessão expirada. Faça login novamente.');
      }

      String message = 'Não foi possível cancelar a reserva.';
      if (response.body.isNotEmpty) {
        try {
          final err = jsonDecode(response.body);
          if (err is Map && err['message'] != null) {
            message = err['message'].toString();
          }
        } catch (_) {}
      }
      if (response.statusCode == 403) message = 'Sem permissão para cancelar esta reserva.';
      if (response.statusCode == 404) message = 'Reserva não encontrada.';
      return ReservaOpResult(success: false, errorMessage: message);
    } catch (e) {
      if (kDebugMode) debugPrint('[API Reservas] cancelar ERRO: $e');
      return ReservaOpResult(
        success: false,
        errorMessage: 'Erro de ligação. Verifique a internet e tente novamente.',
      );
    }
  }
}
