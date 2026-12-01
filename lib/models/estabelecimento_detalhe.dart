import 'dart:convert';
import 'package:flutter/services.dart';

/// Modelo com todos os dados de detalhe de um estabelecimento (ex.: Pizzaria Lisboa).
/// Os dados podem ser carregados de assets/data/*.json.
class EstabelecimentoDetalhe {
  final String id;
  /// ID do utilizador que criou/é dono do estabelecimento (vindo da API, ex.: id_usuario).
  final int? idUsuario;
  final String nome;
  final String preco;
  final String endereco;
  final String codigoPostal;
  final String telefone;
  final String categoria;
  final double classificacao;
  final int totalAvaliacoes;
  final List<String> imagensDestaque;
  final String descricao;
  final double lat;
  final double lng;
  final List<ParadaTransporte> paradasTransporte;
  final AtendimentoDetalhe atendimento;
  final AvaliacoesDetalhe avaliacoes;
  final List<Map<String, dynamic>> posts;
  final List<FotoEstabelecimento> fotos;
  final List<String> filtrosFotos;

  EstabelecimentoDetalhe({
    required this.id,
    this.idUsuario,
    required this.nome,
    required this.preco,
    required this.endereco,
    required this.codigoPostal,
    required this.telefone,
    required this.categoria,
    required this.classificacao,
    required this.totalAvaliacoes,
    required this.imagensDestaque,
    required this.descricao,
    required this.lat,
    required this.lng,
    required this.paradasTransporte,
    required this.atendimento,
    required this.avaliacoes,
    required this.posts,
    required this.fotos,
    required this.filtrosFotos,
  });

  /// Indica se o estabelecimento foi criado pelo utilizador com [userId].
  /// Útil para mostrar "Criado por você" ou restringir edição ao criador.
  bool isCreatedByUser(String? userId) {
    if (userId == null || userId.isEmpty || idUsuario == null) return false;
    return idUsuario == int.tryParse(userId);
  }

  String get enderecoCompleto => '$endereco $codigoPostal';
  String get enderecoTelefone => '$endereco\n$codigoPostal · $telefone';
  String get totalAvaliacoesFormatado => formatarTotalAvaliacoes(totalAvaliacoes);

  static String formatarTotalAvaliacoes(int n) {
    final s = n.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  /// Imagem principal da empresa: usa imagensDestaque da API ou foto_principal (como em reservas).
  static List<String> _parseImagensDestaque(Map<String, dynamic> json) {
    final list = json['imagensDestaque'] as List<dynamic>?;
    if (list != null && list.isNotEmpty) {
      return list
          .map((e) => e == null ? '' : e.toString())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    final fp = json['foto_principal'];
    if (fp != null) {
      final s = fp.toString().trim();
      if (s.isNotEmpty) return [s];
    }
    return [];
  }

  static int? _parseIdUsuario(Map<String, dynamic> json) {
    final v = json['id_usuario'];
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  factory EstabelecimentoDetalhe.fromJson(Map<String, dynamic> json) {
    final loc = json['localizacao'] as Map<String, dynamic>? ?? {};
    final at = json['atendimento'] as Map<String, dynamic>? ?? {};
    final av = json['avaliacoes'] as Map<String, dynamic>? ?? {};
    return EstabelecimentoDetalhe(
      id: json['id']?.toString() ?? '',
      idUsuario: _parseIdUsuario(json),
      nome: json['nome'] as String? ?? '',
      preco: json['preco'] as String? ?? '',
      endereco: json['endereco'] as String? ?? '',
      codigoPostal: json['codigoPostal'] as String? ?? '',
      telefone: json['telefone'] as String? ?? '',
      categoria: json['categoria'] as String? ?? '',
      classificacao: (json['classificacao'] as num?)?.toDouble() ?? 0.0,
      totalAvaliacoes: json['totalAvaliacoes'] as int? ?? 0,
      imagensDestaque: _parseImagensDestaque(json),
      descricao: json['descricao'] as String? ?? '',
      lat: (loc['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (loc['lng'] as num?)?.toDouble() ?? 0.0,
      paradasTransporte: (json['paradasTransporte'] as List<dynamic>?)
              ?.map((e) => ParadaTransporte.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      atendimento: AtendimentoDetalhe.fromJson(at),
      avaliacoes: AvaliacoesDetalhe.fromJson(av),
      posts: (json['posts'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
      fotos: (json['fotos'] as List<dynamic>?)
              ?.map((e) => FotoEstabelecimento.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      filtrosFotos: (json['filtrosFotos'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          ['mostrar todas'],
    );
  }

  static Future<EstabelecimentoDetalhe> loadFromAsset(String assetPath) async {
    final jsonStr = await rootBundle.loadString(assetPath);
    final map = json.decode(jsonStr) as Map<String, dynamic>;
    return EstabelecimentoDetalhe.fromJson(map);
  }
}

class ParadaTransporte {
  final String rua;
  final List<String> linhas;
  final String distancia;

  ParadaTransporte({
    required this.rua,
    required this.linhas,
    required this.distancia,
  });

  static ParadaTransporte fromJson(Map<String, dynamic> json) {
    return ParadaTransporte(
      rua: json['rua'] as String? ?? '',
      linhas: (json['linhas'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
      distancia: json['distancia'] as String? ?? '',
    );
  }
}

class AtendimentoDetalhe {
  final String status;
  final String comodidades;
  final List<BeneficioNivel> beneficios;
  final List<HorarioDia> horarios;

  AtendimentoDetalhe({
    required this.status,
    required this.comodidades,
    required this.beneficios,
    required this.horarios,
  });

  static AtendimentoDetalhe fromJson(Map<String, dynamic> json) {
    return AtendimentoDetalhe(
      status: json['status'] as String? ?? '',
      comodidades: json['comodidades'] as String? ?? '',
      beneficios: (json['beneficios'] as List<dynamic>?)
              ?.map((e) => BeneficioNivel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      horarios: (json['horarios'] as List<dynamic>?)
              ?.map((e) => HorarioDia.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class BeneficioNivel {
  final int nivel;
  final String titulo;
  final String texto;

  BeneficioNivel({required this.nivel, required this.titulo, required this.texto});

  static BeneficioNivel fromJson(Map<String, dynamic> json) {
    return BeneficioNivel(
      nivel: json['nivel'] as int? ?? 0,
      titulo: json['titulo'] as String? ?? '',
      texto: json['texto'] as String? ?? '',
    );
  }
}

class HorarioDia {
  final String dia;
  final String horario;

  HorarioDia({required this.dia, required this.horario});

  static HorarioDia fromJson(Map<String, dynamic> json) {
    return HorarioDia(
      dia: json['dia'] as String? ?? '',
      horario: json['horario'] as String? ?? '',
    );
  }
}

class AvaliacoesDetalhe {
  final AvaliacaoDestaque? destaque;
  final List<CriterioAvaliacao> criterios;
  final List<AvaliacaoItem> lista;

  AvaliacoesDetalhe({
    this.destaque,
    required this.criterios,
    required this.lista,
  });

  static AvaliacoesDetalhe fromJson(Map<String, dynamic> json) {
    final d = json['destaque'] as Map<String, dynamic>?;
    return AvaliacoesDetalhe(
      destaque: d != null ? AvaliacaoDestaque.fromJson(d) : null,
      criterios: (json['criterios'] as List<dynamic>?)
              ?.map((e) => CriterioAvaliacao.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      lista: (json['lista'] as List<dynamic>?)
              ?.map((e) => AvaliacaoItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class AvaliacaoDestaque {
  final String nome;
  final String cargo;
  final double nota;
  final String texto;

  AvaliacaoDestaque({
    required this.nome,
    required this.cargo,
    required this.nota,
    required this.texto,
  });

  static AvaliacaoDestaque fromJson(Map<String, dynamic> json) {
    return AvaliacaoDestaque(
      nome: json['nome'] as String? ?? '',
      cargo: json['cargo'] as String? ?? '',
      nota: (json['nota'] as num?)?.toDouble() ?? 0.0,
      texto: json['texto'] as String? ?? '',
    );
  }
}

class CriterioAvaliacao {
  final String label;
  final double nota;

  CriterioAvaliacao({required this.label, required this.nota});

  static CriterioAvaliacao fromJson(Map<String, dynamic> json) {
    return CriterioAvaliacao(
      label: json['label'] as String? ?? '',
      nota: (json['nota'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AvaliacaoItem {
  final String nome;
  final String cargo;
  final double nota;
  final String texto;
  final List<String> imagens;
  final int util;

  AvaliacaoItem({
    required this.nome,
    required this.cargo,
    required this.nota,
    required this.texto,
    required this.imagens,
    required this.util,
  });

  static AvaliacaoItem fromJson(Map<String, dynamic> json) {
    return AvaliacaoItem(
      nome: json['nome'] as String? ?? '',
      cargo: json['cargo'] as String? ?? '',
      nota: (json['nota'] as num?)?.toDouble() ?? 0.0,
      texto: json['texto'] as String? ?? '',
      imagens: (json['imagens'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
      util: json['util'] as int? ?? 0,
    );
  }
}

class FotoEstabelecimento {
  final String img;
  final String filtro;

  FotoEstabelecimento({required this.img, required this.filtro});

  static FotoEstabelecimento fromJson(Map<String, dynamic> json) {
    return FotoEstabelecimento(
      img: json['img'] as String? ?? '',
      filtro: json['filtro'] as String? ?? '',
    );
  }
}
