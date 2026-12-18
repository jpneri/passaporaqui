/// Eco do que a API calculou ao tratar o GET (crédito diário, limites). Só leitura no cliente.
class XpCreditoDiario {
  final String dataLisboa;
  final int adicionados;
  final int ativosAtuais;
  final int limiteAtivos;

  const XpCreditoDiario({
    required this.dataLisboa,
    required this.adicionados,
    required this.ativosAtuais,
    required this.limiteAtivos,
  });

  factory XpCreditoDiario.fromJson(Map<String, dynamic> json) {
    return XpCreditoDiario(
      dataLisboa: _asString(json['data_lisboa']) ?? '',
      adicionados: _asInt(json['adicionados']) ?? 0,
      ativosAtuais: _asInt(json['ativos_atuais']) ?? 0,
      limiteAtivos: _asInt(json['limite_ativos']) ?? 80,
    );
  }

  static XpCreditoDiario? tryParse(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    return XpCreditoDiario.fromJson(raw);
  }

  static int? _asInt(Object? v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static String? _asString(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}

/// Bilhete XP (`user_xp_tickets`), alinhado com GET /api/v1/xp/tickets.
class XpTicket {
  final int id;
  final int userId;
  final String? codigoExterno;
  final String? titulo;
  final String? descricao;
  final int pontosXp;
  final String? xmlConteudo;
  final XpTicketEstado estado;
  final DateTime? validoDe;
  final DateTime? validoAte;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const XpTicket({
    required this.id,
    required this.userId,
    this.codigoExterno,
    this.titulo,
    this.descricao,
    required this.pontosXp,
    this.xmlConteudo,
    required this.estado,
    this.validoDe,
    this.validoAte,
    this.createdAt,
    this.updatedAt,
  });

  factory XpTicket.fromJson(Map<String, dynamic> json) {
    return XpTicket(
      id: _asInt(json['id']) ?? 0,
      userId: _asInt(json['user_id']) ?? 0,
      codigoExterno: _asString(json['codigo_externo']),
      titulo: _asString(json['titulo']),
      descricao: _asString(json['descricao']),
      pontosXp: _asInt(json['pontos_xp']) ?? 0,
      xmlConteudo: _asString(json['xml_conteudo']),
      estado: XpTicketEstado.fromApi(_asString(json['estado'])),
      validoDe: _parseDateTime(_asString(json['valido_de'])),
      validoAte: _parseDateTime(_asString(json['valido_ate'])),
      createdAt: _parseDateTime(_asString(json['created_at'])),
      updatedAt: _parseDateTime(_asString(json['updated_at'])),
    );
  }

  static int? _asInt(Object? v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static String? _asString(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  /// API devolve frequentemente `"2026-12-31 23:59:59"` (espaço em vez de `T`).
  static DateTime? _parseDateTime(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final normalized = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
    return DateTime.tryParse(normalized);
  }
}

enum XpTicketEstado {
  ativo,
  usado,
  expirado,
  cancelado,
  desconhecido;

  static XpTicketEstado fromApi(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'ativo':
        return XpTicketEstado.ativo;
      case 'usado':
        return XpTicketEstado.usado;
      case 'expirado':
        return XpTicketEstado.expirado;
      case 'cancelado':
        return XpTicketEstado.cancelado;
      default:
        return XpTicketEstado.desconhecido;
    }
  }

  String get labelPt {
    switch (this) {
      case XpTicketEstado.ativo:
        return 'Ativo';
      case XpTicketEstado.usado:
        return 'Usado';
      case XpTicketEstado.expirado:
        return 'Expirado';
      case XpTicketEstado.cancelado:
        return 'Cancelado';
      case XpTicketEstado.desconhecido:
        return '—';
    }
  }
}

/// Bilhetes ativos consumidos ao concluir a votação em estabelecimentos.
const int kXpTicketsCustoVotarEstabelecimentos = 5;

/// Bilhetes ativos deduzidos ao submeter o registo completo do estabelecimento (criar-completo).
const int kXpTicketsCustoRegistrarEstabelecimento = 10;

/// Bilhetes ativos deduzidos por cada check-in no estabelecimento (sheet Check-in).
const int kXpTicketsCustoCheckin = 10;

/// Mostrar aviso de consumo só quando restam estes bilhetes ativos ou menos.
const int kXpTicketsAvisoSaldoBaixo = 20;

/// Esconde o aviso enquanto o saldo não é conhecido; mostra só com ≤ [kXpTicketsAvisoSaldoBaixo].
bool deveMostrarAvisoConsumoTickets(int? ativosAtuais) {
  if (ativosAtuais == null) return false;
  return ativosAtuais <= kXpTicketsAvisoSaldoBaixo;
}

/// Valores aceites em `?estado=` na API.
const Set<String> kXpTicketEstadoQueryValues = {
  'ativo',
  'usado',
  'expirado',
  'cancelado',
};

/// Resultado de GET /xp/tickets.
class XpTicketsListOutcome {
  final List<XpTicket> tickets;
  final XpCreditoDiario? creditoDiario;
  final bool unauthorized;
  final bool userNotFound;
  final bool serverError;
  final bool success;

  const XpTicketsListOutcome({
    required this.tickets,
    this.creditoDiario,
    this.unauthorized = false,
    this.userNotFound = false,
    this.serverError = false,
    this.success = false,
  });
}

/// Resultado de GET /xp/tickets/{id}.
class XpTicketDetailOutcome {
  final XpTicket? ticket;
  final XpCreditoDiario? creditoDiario;
  final bool unauthorized;
  final bool notFound;
  final bool badRequest;
  final bool serverError;
  final bool success;

  const XpTicketDetailOutcome({
    this.ticket,
    this.creditoDiario,
    this.unauthorized = false,
    this.notFound = false,
    this.badRequest = false,
    this.serverError = false,
    this.success = false,
  });
}

/// Resultado de verificar saldo ativo + POST deduzir (fluxos como votação).
class XpTicketsConsumoOutcome {
  final bool ok;
  final String? mensagem;
  final int? ativosDisponiveis;
  final int? necessarios;
  final int? ativosRestantes;

  const XpTicketsConsumoOutcome({
    required this.ok,
    this.mensagem,
    this.ativosDisponiveis,
    this.necessarios,
    this.ativosRestantes,
  });

  factory XpTicketsConsumoOutcome.sucesso(int ativosRestantes) {
    return XpTicketsConsumoOutcome(ok: true, ativosRestantes: ativosRestantes);
  }

  factory XpTicketsConsumoOutcome.insuficiente({
    required int ativos,
    required int necessarios,
  }) {
    return XpTicketsConsumoOutcome(
      ok: false,
      mensagem:
          'Não tem bilhetes ativos suficientes. São necessários $necessarios; tem $ativos.',
      ativosDisponiveis: ativos,
      necessarios: necessarios,
    );
  }
}

/// Resultado de POST /xp/tickets/deduzir.
class XpTicketsDeduzirOutcome {
  final bool success;
  final String? message;
  final int deduzidos;
  final List<int> ids;
  final int ativosRestantes;
  final bool badRequest;
  final bool unauthorized;
  final bool serverError;

  const XpTicketsDeduzirOutcome({
    this.success = false,
    this.message,
    this.deduzidos = 0,
    this.ids = const [],
    this.ativosRestantes = 0,
    this.badRequest = false,
    this.unauthorized = false,
    this.serverError = false,
  });
}
