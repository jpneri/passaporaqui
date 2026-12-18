import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:carris_passageiro/api/api_config.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:http/http.dart' as http;

/// Serviço para a API de pontos de experiência (XP).
/// Todas as rotas exigem JWT (Bearer).
class XpService {
  final PreferencesService _preferencesService;

  XpService(this._preferencesService);

  static String _debugBodyPreview(String body, [int max = 2400]) {
    final t = body.trim();
    if (t.length <= max) return t;
    return '${t.substring(0, max)}… (${t.length} chars total)';
  }

  static void _debugProfileLog(String title, String message) {
    if (!kDebugMode) return;
    // ignore: avoid_print
    print('[Perfil API] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    // ignore: avoid_print
    print('[Perfil API] $title');
    // ignore: avoid_print
    print('[Perfil API] $message');
    // ignore: avoid_print
    print('[Perfil API] ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  }

  /// Devolve o número de transações XP com [referenciaTipoId] (id em xp_referencia_tipo).
  /// Retorna null em caso de erro.
  Future<int?> getContagemPorReferenciaTipoId(int referenciaTipoId) async {
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/contagem').replace(
      queryParameters: {'referencia_tipo_id': referenciaTipoId.toString()},
    );
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200 || response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is int) return decoded;
      if (decoded is Map<String, dynamic>) {
        final c = decoded['contagem'] ?? decoded['count'];
        if (c is int) return c;
        if (c != null) return int.tryParse(c.toString());
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Compatibilidade: contagem por slug (envia referencia_tipo_id do slug conhecido).
  /// Preferir [getContagemPorReferenciaTipoId] quando tiver o id.
  Future<int?> getContagemPorReferencia(String referenciaTipo) async {
    final id = _slugToId(referenciaTipo);
    if (id != null) return getContagemPorReferenciaTipoId(id);
    // Fallback: API antiga por query referencia_tipo (se ainda existir)
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/contagem').replace(
      queryParameters: {'referencia_tipo': referenciaTipo},
    );
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200 || response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is int) return decoded;
      if (decoded is Map<String, dynamic>) {
        final c = decoded['contagem'] ?? decoded['count'];
        if (c is int) return c;
        if (c != null) return int.tryParse(c.toString());
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static int? _slugToId(String ref) {
    switch (ref) {
      case 'onboarding':
      case 'indicar_local':
        return XpReferenciaTipo.registrarEstabelecimentos;
      case 'login_semanal':
        return XpReferenciaTipo.loginSemanal;
      default:
        return null;
    }
  }

  /// Devolve o saldo atual do utilizador autenticado.
  Future<int?> getSaldo() async {
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return null;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/saldo');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode != 200 || response.body.isEmpty) return null;
      final decoded = jsonDecode(response.body);
      final body = decoded is Map<String, dynamic> ? decoded : null;
      if (body == null) return null;
      final saldo = body['saldo'];
      if (saldo is int) return saldo;
      if (saldo != null) return int.tryParse(saldo.toString());
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Adiciona pontos (crédito) ao utilizador.
  /// [referenciaTipoId]: id em xp_referencia_tipo (ex.: login_semanal=1, registrar_estabelecimentos=2).
  /// [referenciaEntidadeId]: opcional, ex. id da user_indication quando referenciaTipoId == user_indication.
  Future<bool> adicionar({
    required int pontos,
    required int referenciaTipoId,
    int? referenciaEntidadeId,
  }) async {
    if (pontos <= 0) return false;

    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return false;

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/adicionar');
    final body = <String, dynamic>{
      'pontos': pontos,
      'referencia_tipo_id': referenciaTipoId,
    };
    if (referenciaEntidadeId != null) {
      body['referencia_entidade_id'] = referenciaEntidadeId;
    }

    final bodyJson = jsonEncode(body);
    // ignore: avoid_print
    print('[XP adicionar] BODY: $bodyJson');

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: bodyJson,
      );
      // ignore: avoid_print
      print('[XP adicionar] status=${response.statusCode} body=${response.body}');
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e, st) {
      // ignore: avoid_print
      print('[XP adicionar] Exceção: $e');
      // ignore: avoid_print
      print('[XP adicionar] Stack: $st');
      return false;
    }
  }

  /// Lista de elementos do percurso semanal (da API ou default).
  /// GET /percurso-semanal/elementos ou equivalente.
  Future<List<PercursoElemento>> getPercursoSemanalElementos() async {
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return XpReferenciaTipo.percursoSemanalDefault;
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/percurso-semanal/elementos');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200 || response.body.isEmpty) {
        return XpReferenciaTipo.percursoSemanalDefault;
      }
      final decoded = jsonDecode(response.body);
      final list = decoded is List ? decoded : (decoded is Map ? (decoded['elementos'] ?? decoded['data']) : null);
      if (list is! List || list.isEmpty) return XpReferenciaTipo.percursoSemanalDefault;
      return list
          .map((e) => e is Map<String, dynamic> ? PercursoElemento.fromJson(e) : null)
          .whereType<PercursoElemento>()
          .toList()
        ..sort((a, b) => a.ordem.compareTo(b.ordem));
    } catch (_) {
      return XpReferenciaTipo.percursoSemanalDefault;
    }
  }

  /// IDs dos elementos do percurso concluídos na semana atual (para certinho dinâmico).
  /// GET /xp/percurso-semanal/concluidos ou /xp/concluidos-semana.
  Future<List<int>> getConcluidosEstaSemana() async {
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) return [];

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/percurso-semanal/concluidos');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200 || response.body.isEmpty) return [];
      final decoded = jsonDecode(response.body);
      final list = decoded is List
          ? decoded
          : (decoded is Map ? (decoded['concluidos'] ?? decoded['referencia_tipo_ids']) : null);
      if (list is! List) return [];
      return list.map((e) => e is int ? e : int.tryParse(e.toString())).whereType<int>().toList();
    } catch (_) {
      return [];
    }
  }

  /// Configuração de nível/rank para a UI do perfil (saldo, próximo marco, título).
  /// GET /xp/nivel ou /xp/perfil - quando a API expor.
  Future<XpNivelConfig?> getNivelConfig({bool debugLog = false}) async {
    final token = await _preferencesService.getToken();
    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/nivel');
    if (token == null || token.isEmpty) {
      if (debugLog) {
        _debugProfileLog(
          'GET /xp/nivel — sem token',
          'Pedido não enviado (utilizador sem sessão).',
        );
      }
      return null;
    }

    if (debugLog) {
      _debugProfileLog(
        'GET /xp/nivel — pedido',
        'URL: $uri\nAuthorization: Bearer *** (token presente, ${token.length} chars)',
      );
    }

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      final body = response.body;

      XpNivelConfig? result;
      if (response.statusCode == 200 && body.isNotEmpty) {
        try {
          final decoded = jsonDecode(body) as Map<String, dynamic>?;
          if (decoded != null) {
            final saldo = decoded['saldo'] ?? decoded['xp_atual'];
            final proximo = decoded['proximo_marco'] ?? decoded['xp_proximo'];
            final titulo = decoded['titulo'] ?? decoded['rank'];
            result = XpNivelConfig(
              saldo: saldo is int ? saldo : int.tryParse(saldo?.toString() ?? '') ?? 0,
              proximoMarco:
                  proximo is int ? proximo : int.tryParse(proximo?.toString() ?? '') ?? 2000,
              titulo: titulo is String ? titulo : (titulo?.toString() ?? 'Caçador de Recompensas'),
            );
          }
        } catch (_) {
          result = null;
        }
      }

      if (debugLog) {
        if (result != null) {
          _debugProfileLog(
            'GET /xp/nivel — resposta OK',
            'STATUS: ${response.statusCode}\nBODY (preview):\n${_debugBodyPreview(body)}\n\n'
            'Interpretado na UI: saldo=${result.saldo}, próximo_marco=${result.proximoMarco}, título="${result.titulo}"',
          );
        } else {
          _debugProfileLog(
            'GET /xp/nivel — resposta (sem [XpNivelConfig] válido)',
            'STATUS: ${response.statusCode}\nBODY: ${body.isEmpty ? "(vazio)" : _debugBodyPreview(body)}',
          );
        }
      }

      return result;
    } catch (e, st) {
      if (debugLog) {
        _debugProfileLog(
          'GET /xp/nivel — exceção',
          '$e\n$st',
        );
      }
      return null;
    }
  }

  /// Lista bilhetes XP do utilizador autenticado.
  ///
  /// O **crédito diário** (até 80 ativos, calendário Lisboa, etc.) é aplicado **só no servidor**
  /// quando este GET corre; o cliente não calcula nem decide crédito — apenas chama e, se a API
  /// enviar `credito_diario`, pode mostrá-lo na UI.
  Future<XpTicketsListOutcome> getTickets({
    String? estado,
    bool debugLog = false,
  }) async {
    final token = await _preferencesService.getToken();

    final params = <String, String>{};
    final e = estado?.trim().toLowerCase();
    if (e != null && e.isNotEmpty && kXpTicketEstadoQueryValues.contains(e)) {
      params['estado'] = e;
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/tickets').replace(
      queryParameters: params.isEmpty ? null : params,
    );

    if (token == null || token.isEmpty) {
      if (debugLog) {
        _debugProfileLog(
          'GET /xp/tickets — sem token',
          'URL: $uri\nPedido não enviado (utilizador sem sessão).',
        );
      }
      return const XpTicketsListOutcome(
        tickets: [],
        unauthorized: true,
      );
    }

    if (debugLog) {
      _debugProfileLog(
        'GET /xp/tickets — pedido',
        'URL: $uri\nAuthorization: Bearer *** (token presente, ${token.length} chars)',
      );
    }

    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      final body = response.body;

      XpTicketsListOutcome outcome;
      if (response.statusCode == 401) {
        outcome = const XpTicketsListOutcome(tickets: [], unauthorized: true);
      } else if (response.statusCode == 404) {
        outcome = const XpTicketsListOutcome(tickets: [], userNotFound: true);
      } else if (response.statusCode == 500) {
        outcome = const XpTicketsListOutcome(tickets: [], serverError: true);
      } else if (response.statusCode != 200 || body.isEmpty) {
        outcome = const XpTicketsListOutcome(tickets: []);
      } else {
        final decoded = jsonDecode(body);
        XpCreditoDiario? credito;
        if (decoded is Map<String, dynamic>) {
          credito = XpCreditoDiario.tryParse(decoded['credito_diario']);
        }
        final rawList = decoded is Map<String, dynamic>
            ? decoded['tickets']
            : (decoded is List ? decoded : null);
        if (rawList is! List) {
          outcome = XpTicketsListOutcome(
            tickets: const [],
            creditoDiario: credito,
            success: true,
          );
        } else {
          final tickets = rawList
              .map((e) => e is Map<String, dynamic> ? XpTicket.fromJson(e) : null)
              .whereType<XpTicket>()
              .toList();
          outcome = XpTicketsListOutcome(
            tickets: tickets,
            creditoDiario: credito,
            success: true,
          );
        }
      }

      if (debugLog) {
        final o = outcome;
        final summary = StringBuffer()
          ..writeln('STATUS: ${response.statusCode}')
          ..writeln(
            'Resultado: success=${o.success}, unauthorized=${o.unauthorized}, userNotFound=${o.userNotFound}, serverError=${o.serverError}')
          ..writeln('Bilhetes parseados: ${o.tickets.length}');
        final c = o.creditoDiario;
        if (c != null) {
          summary.writeln(
            'credito_diario: data=${c.dataLisboa}, +${c.adicionados}, ativos=${c.ativosAtuais}/${c.limiteAtivos}',
          );
        }
        if (o.tickets.isNotEmpty) {
          summary.writeln('IDs: ${o.tickets.map((t) => t.id).join(", ")}');
        }
        summary.writeln(
          'BODY (preview): ${body.isEmpty ? "(vazio)" : _debugBodyPreview(body)}');
        _debugProfileLog('GET /xp/tickets — resposta', summary.toString());
      }

      return outcome;
    } catch (e, st) {
      if (debugLog) {
        _debugProfileLog(
          'GET /xp/tickets — exceção',
          '$e\n$st',
        );
      }
      return const XpTicketsListOutcome(tickets: []);
    }
  }

  /// Detalhe de um bilhete por id (só se pertencer ao utilizador do JWT).
  ///
  /// O servidor pode aplicar o crédito diário neste GET tal como na lista; o cliente só invoca.
  Future<XpTicketDetailOutcome> getTicketById(int id) async {
    if (id <= 0) {
      return const XpTicketDetailOutcome(badRequest: true);
    }
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return const XpTicketDetailOutcome(unauthorized: true);
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/tickets/$id');
    try {
      final response = await http.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 401) {
        return const XpTicketDetailOutcome(unauthorized: true);
      }
      if (response.statusCode == 400) {
        return const XpTicketDetailOutcome(badRequest: true);
      }
      if (response.statusCode == 404) {
        return const XpTicketDetailOutcome(notFound: true);
      }
      if (response.statusCode == 500) {
        return const XpTicketDetailOutcome(serverError: true);
      }
      if (response.statusCode != 200 || response.body.isEmpty) {
        return const XpTicketDetailOutcome();
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const XpTicketDetailOutcome();
      }
      final credito = XpCreditoDiario.tryParse(decoded['credito_diario']);
      final ticket = XpTicket.fromJson(decoded);
      return XpTicketDetailOutcome(
        ticket: ticket,
        creditoDiario: credito,
        success: true,
      );
    } catch (_) {
      return const XpTicketDetailOutcome();
    }
  }

  /// Marca [quantidade] bilhetes ativos como usados (mais antigos primeiro).
  /// POST /xp/tickets/deduzir — regra e validação só na API (não aplica crédito diário).
  Future<XpTicketsDeduzirOutcome> deduzirTickets(int quantidade) async {
    if (quantidade <= 0) {
      return const XpTicketsDeduzirOutcome(badRequest: true);
    }
    final token = await _preferencesService.getToken();
    if (token == null || token.isEmpty) {
      return const XpTicketsDeduzirOutcome(unauthorized: true);
    }

    final uri = Uri.parse('${ApiConfig.apiBaseUrl}/xp/tickets/deduzir');
    final bodyJson = jsonEncode({'quantidade': quantidade});

    try {
      final response = await http.post(
        uri,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: bodyJson,
      );
      final body = response.body;

      if (response.statusCode == 401) {
        return const XpTicketsDeduzirOutcome(unauthorized: true);
      }
      if (response.statusCode == 400) {
        return XpTicketsDeduzirOutcome(
          badRequest: true,
          message: body.isNotEmpty ? body : null,
        );
      }
      if (response.statusCode == 500) {
        return const XpTicketsDeduzirOutcome(serverError: true);
      }
      if (response.statusCode != 200 || body.isEmpty) {
        return const XpTicketsDeduzirOutcome();
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        return const XpTicketsDeduzirOutcome();
      }

      final idsRaw = decoded['ids'];
      final ids = idsRaw is List
          ? idsRaw.map((e) => e is int ? e : int.tryParse(e.toString())).whereType<int>().toList()
          : <int>[];

      final deduzidos = decoded['deduzidos'] is int
          ? decoded['deduzidos'] as int
          : int.tryParse(decoded['deduzidos']?.toString() ?? '') ?? 0;
      final ativosRestantes = decoded['ativos_restantes'] is int
          ? decoded['ativos_restantes'] as int
          : int.tryParse(decoded['ativos_restantes']?.toString() ?? '') ?? 0;
      final msg = decoded['message']?.toString();

      return XpTicketsDeduzirOutcome(
        success: true,
        message: msg,
        deduzidos: deduzidos,
        ids: ids,
        ativosRestantes: ativosRestantes,
      );
    } catch (_) {
      return const XpTicketsDeduzirOutcome();
    }
  }

  /// GET bilhetes ativos (e `credito_diario` se existir), confirma saldo ≥ [quantidade], depois `POST .../deduzir`.
  /// Reutilizar em qualquer fluxo que consuma bilhetes (ex.: votação com [kXpTicketsCustoVotarEstabelecimentos]).
  Future<XpTicketsConsumoOutcome> verificarEConsumirBilhetes(int quantidade) async {
    if (quantidade <= 0) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Quantidade de bilhetes inválida.',
      );
    }

    final listOut = await getTickets(estado: 'ativo');
    if (listOut.unauthorized) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Inicie sessão novamente para usar bilhetes.',
      );
    }
    if (listOut.userNotFound) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Não foi possível verificar bilhetes. Conta não encontrada.',
      );
    }
    if (!listOut.success) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Não foi possível verificar bilhetes. Tente novamente.',
      );
    }

    final ativos = listOut.creditoDiario?.ativosAtuais ?? listOut.tickets.length;
    if (ativos < quantidade) {
      return XpTicketsConsumoOutcome.insuficiente(
        ativos: ativos,
        necessarios: quantidade,
      );
    }

    final ded = await deduzirTickets(quantidade);
    if (ded.success) {
      return XpTicketsConsumoOutcome.sucesso(ded.ativosRestantes);
    }
    if (ded.unauthorized) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Inicie sessão novamente para usar bilhetes.',
      );
    }
    if (ded.badRequest) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem:
            'Não foi possível consumir bilhetes. Verifique se tem bilhetes ativos suficientes.',
      );
    }
    if (ded.serverError) {
      return const XpTicketsConsumoOutcome(
        ok: false,
        mensagem: 'Erro no servidor ao consumir bilhetes. Tente mais tarde.',
      );
    }
    return const XpTicketsConsumoOutcome(
      ok: false,
      mensagem: 'Não foi possível consumir bilhetes. Tente novamente.',
    );
  }

  /// Saldo de bilhetes ativos. `null` se ainda não for possível decidir o aviso.
  Future<int?> getAtivosAtuais() async {
    final out = await getTickets(estado: 'ativo');
    if (out.unauthorized || out.userNotFound || out.serverError) return null;
    if (!out.success && out.creditoDiario == null) return null;
    return out.creditoDiario?.ativosAtuais ?? out.tickets.length;
  }
}

/// Dados de nível/rank para o perfil (valores dinâmicos).
class XpNivelConfig {
  final int saldo;
  final int proximoMarco;
  final String titulo;

  const XpNivelConfig({
    required this.saldo,
    required this.proximoMarco,
    required this.titulo,
  });

  double get progress => proximoMarco > 0 ? (saldo / proximoMarco).clamp(0.0, 1.0) : 0.0;
}
