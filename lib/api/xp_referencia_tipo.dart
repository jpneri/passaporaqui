/// IDs e dados dos tipos de referência XP (tabela xp_referencia_tipo).
/// Usado para enviar o motivo correto ao registar XP e para o percurso semanal dinâmico.
class XpReferenciaTipo {
  XpReferenciaTipo._();

  /// IDs fixos alinhados com a base de dados (xp_referencia_tipo).
  static const int loginSemanal = 1;
  static const int registrarEstabelecimentos = 2;
  static const int votarEstabelecimentos = 3;
  static const int avaliarEstabelecimento = 4;
  static const int checkinEstabelecimento = 5;
  static const int userIndication = 6;

  /// Lista default dos elementos do percurso semanal (ordem de exibição).
  /// A API pode devolver outra lista; estes são fallback e para navegação por índice.
  static const List<PercursoElemento> percursoSemanalDefault = [
    PercursoElemento(
      id: registrarEstabelecimentos,
      slug: 'registrar_estabelecimentos',
      label: 'registar\nestabelecimentos',
      pontos: 50,
      ordem: 2,
      assetImg: 'assets/images/selo_1.png',
    ),
    PercursoElemento(
      id: votarEstabelecimentos,
      slug: 'votar_estabelecimentos',
      label: 'votar em\nestabelecimentos',
      pontos: 50,
      ordem: 3,
      assetImg: 'assets/images/selo_2.png',
    ),
    PercursoElemento(
      id: avaliarEstabelecimento,
      slug: 'avaliar_estabelecimento',
      label: 'avaliar um\nestabelecimento',
      pontos: 50,
      ordem: 4,
      assetImg: 'assets/images/selo_3.png',
    ),
    PercursoElemento(
      id: checkinEstabelecimento,
      slug: 'checkin_estabelecimento',
      label: 'checkin em um\nestabelecimento',
      pontos: 50,
      ordem: 5,
      assetImg: 'assets/images/selo_4.png',
    ),
  ];
}

/// Um elemento do percurso semanal (vindo da API ou default).
class PercursoElemento {
  final int id;
  final String slug;
  final String label;
  final int pontos;
  final int ordem;
  final String assetImg;

  const PercursoElemento({
    required this.id,
    required this.slug,
    required this.label,
    required this.pontos,
    required this.ordem,
    required this.assetImg,
  });

  String get xpLabel => '$pontos XP';

  factory PercursoElemento.fromJson(Map<String, dynamic> json) {
    final slug = json['slug'] as String?;
    final id = json['id'] as int?;
    final hasSlug = slug != null && slug.trim().isNotEmpty;
    return PercursoElemento(
      id: id ?? 0,
      slug: slug ?? '',
      label: (json['label'] as String? ?? '').replaceAll(' ', '\n'),
      pontos: json['pontos'] as int? ?? 50,
      ordem: json['ordem'] as int? ?? 0,
      assetImg: hasSlug ? _assetForSlug(slug) : _assetForId(id),
    );
  }

  /// Asset por id (quando a API não envia slug).
  static String _assetForId(int? id) {
    switch (id) {
      case 2:
        return 'assets/images/selo_1.png'; // registrar_estabelecimentos
      case 3:
        return 'assets/images/selo_2.png'; // votar_estabelecimentos
      case 4:
        return 'assets/images/selo_3.png'; // avaliar_estabelecimento
      case 5:
        return 'assets/images/selo_4.png'; // checkin_estabelecimento
      default:
        return 'assets/images/selo_1.png';
    }
  }

  static String _assetForSlug(String? slug) {
    switch (slug) {
      case 'registrar_estabelecimentos':
        return 'assets/images/selo_1.png';
      case 'votar_estabelecimentos':
        return 'assets/images/selo_2.png';
      case 'avaliar_estabelecimento':
        return 'assets/images/selo_3.png';
      case 'checkin_estabelecimento':
        return 'assets/images/selo_4.png';
      default:
        return 'assets/images/selo_1.png';
    }
  }
}
