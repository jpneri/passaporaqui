import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import '../filtros_page.dart';
import '../filtros_page_gastronomia.dart';
import '../filtros_page_lazer_cultura.dart';
import '../empresa_detalhe_page.dart';

class FavoritosContent extends StatefulWidget {
  /// Quando true, a aba Favoritos está visível no bottom nav; usado para recarregar ao abrir.
  final bool isSelected;

  const FavoritosContent({Key? key, this.isSelected = false}) : super(key: key);

  @override
  State<FavoritosContent> createState() => _FavoritosContentState();
}

/// Nomes de categorias na mesma ordem que FiltrosPageGastronomia (índice 0 = "todas").
const List<String> _categoriasGastronomiaNomes = [
  'todas', 'portuguesa', 'italiana', 'brasileira',
  'japonesa', 'chinesa', 'fast food', 'indiana',
  'vegetariana', 'pequeno-almoço', 'mexicana',
  'doces', 'pastelaria',
];

/// Nomes de categorias na mesma ordem que FiltrosPageLazerCultura (índice 0 = "todas").
const List<String> _categoriasLazerNomes = [
  'todas',
  'centro comercial',
  'ponto turístico',
  'parque',
  'teatro',
];

const List<String> _outrosFiltrosNomes = [
  'aberto agora',
  'aceita reserva',
  'com beneficios para mim',
];

const List<String> _tiposNovidadeNomes = [
  'todas',
  'beneficios',
  'eventos',
];

class _FavoritosContentState extends State<FavoritosContent>
    with TickerProviderStateMixin {
  bool filtrosAtivosNovidades = false;
  bool filtrosAtivosGastronomia = false;
  bool filtrosAtivosLazer = false;
  int tipoNovidadeNovidades = 0;
  List<int> categoriaNovidades = [];
  List<bool> outrosNovidades = [false, false, false];

  int tipoNovidadeGastronomia = 0;
  List<int> categoriaGastronomia = [];
  List<bool> outrosGastronomia = [false, false, false];

  int tipoNovidadeLazer = 0;
  List<int> categoriaLazer = [];
  List<bool> outrosLazer = [false, false, false];

  int selectedTab = 0; // 0: novidades, 1: gastronomia, 2: lazer e cultura

  late final PreferencesService _preferencesService;
  late final EstabelecimentosService _estabelecimentosService;
  List<Map<String, dynamic>> _favoritosGastronomia = [];
  bool _loadingFavoritosGastronomia = false;
  List<Map<String, dynamic>> _postsFavoritos = [];
  bool _loadingPostsFavoritos = false;
  List<Map<String, dynamic>> _favoritosLazer = [];
  bool _loadingFavoritosLazer = false;

  final tabs = ['novidades', 'gastronomia', 'lazer e cultura'];

  // Sistema de curtidas para novidades (sincronizado com API: likes_count, user_has_liked)
  final Map<String, bool> _curtidasNovidades = {};
  final Map<String, int> _contadorCurtidasNovidades = {};
  // Posts já registados como visualizados nesta sessão (evitar chamadas repetidas)
  final Set<String> _postsViewedNovidades = {};

  // Sistema de curtidas para gastronomia
  final Map<String, bool> _curtidasGastronomia = {};
  final Map<String, int> _contadorCurtidasGastronomia = {
    'Xizum': 145,
    'Osteria Policarpo': 89,
    'Pizzaria Lisboa': 127,
    'Cantina 67': 178,
    'Naruto': 234,
    'Guacamole': 167,
  };

  // Sistema de curtidas para lazer
  final Map<String, bool> _curtidasLazer = {};
  final Map<String, int> _contadorCurtidasLazer = {
    'Cinema São Jorge': 189,
    'Museu Nacional': 267,
    'Teatro Nacional': 145,
    'Parque das Nações': 312,
    'Oceanário de Lisboa': 423,
    'Centro Cultural': 198,
  };

  // Controladores de animação para cada post
  final Map<String, AnimationController> _animationControllers = {};
  final Map<String, Animation<double>> _scaleAnimations = {};
  final Map<String, Animation<double>> _rotationAnimations = {};

  bool _wasSelected = false;

  @override
  void initState() {
    super.initState();
    _preferencesService = PreferencesService();
    _estabelecimentosService = EstabelecimentosService(_preferencesService);
    _preferencesService.init().then((_) {
      if (mounted) {
        _loadPostsFavoritos();
        _loadFavoritosGastronomia();
        _loadFavoritosLazer();
      }
    });
  }

  /// Recarrega os dados da aba [tabIndex] (0=novidades, 1=gastronomia, 2=lazer). Chamado ao trocar de aba.
  void _loadForTab(int tabIndex) {
    switch (tabIndex) {
      case 0:
        _loadPostsFavoritos();
        break;
      case 1:
        _loadFavoritosGastronomia();
        break;
      case 2:
        _loadFavoritosLazer();
        break;
    }
  }

  static const Color _skeletonColor = Color(0xFFE0E0E0);

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, _) => _buildSkeletonCard(),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: _skeletonColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 14,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _skeletonColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 12,
                  width: 100,
                  decoration: BoxDecoration(
                    color: _skeletonColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonNovidades() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewPadding.bottom + 40,
      ),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEEEEEE)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _skeletonColor,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: _skeletonColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 120,
                      decoration: BoxDecoration(
                        color: _skeletonColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: _skeletonColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant FavoritosContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !_wasSelected) {
      _wasSelected = true;
      _loadForTab(selectedTab);
    } else if (!widget.isSelected) {
      _wasSelected = false;
    }
  }

  @override
  void dispose() {
    // Dispose de todos os controladores de animação
    for (var controller in _animationControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Constrói o mapa de filtros para a API busca_favoritos_filtro a partir do estado da aba gastronomia.
  Map<String, dynamic> _buildFiltrosGastronomia() {
    final catIndices = categoriaGastronomia.where((c) => c != 0).toList();
    final categoria = catIndices.isEmpty
        ? 'todas'
        : _categoriasGastronomiaNomes[
            catIndices.first.clamp(0, _categoriasGastronomiaNomes.length - 1)];
    return {
      'aberto_agora': outrosGastronomia.length > 0 ? outrosGastronomia[0] : false,
      'aceita_reserva': outrosGastronomia.length > 1 ? outrosGastronomia[1] : false,
      'com_beneficios': outrosGastronomia.length > 2 ? outrosGastronomia[2] : false,
      'pet_friendly': false,
      'opcoes_veganas': false,
      'opcoes_vegetarianas': false,
      'opcoes_sem_glutem': false,
      'opcoes_sem_lactose': false,
      'categoria': categoria,
      'regiao': <String>[],
    };
  }

  /// Constrói filtros para a aba novidades (mesma estrutura; categorias = FiltrosPage).
  Map<String, dynamic> _buildFiltrosNovidades() {
    final catIndices = categoriaNovidades.where((c) => c != 0).toList();
    final categoria = catIndices.isEmpty
        ? 'todas'
        : _categoriasGastronomiaNomes[
            catIndices.first.clamp(0, _categoriasGastronomiaNomes.length - 1)];
    return {
      'aberto_agora': outrosNovidades.length > 0 ? outrosNovidades[0] : false,
      'aceita_reserva': outrosNovidades.length > 1 ? outrosNovidades[1] : false,
      'com_beneficios': outrosNovidades.length > 2 ? outrosNovidades[2] : false,
      'pet_friendly': false,
      'opcoes_veganas': false,
      'opcoes_vegetarianas': false,
      'opcoes_sem_glutem': false,
      'opcoes_sem_lactose': false,
      'categoria': categoria,
      'regiao': <String>[],
    };
  }

  /// Constrói filtros para a aba lazer e cultura.
  Map<String, dynamic> _buildFiltrosLazer() {
    final catIndices = categoriaLazer.where((c) => c != 0).toList();
    final categoria = catIndices.isEmpty
        ? 'todas'
        : _categoriasLazerNomes[
            catIndices.first.clamp(0, _categoriasLazerNomes.length - 1)];
    return {
      'aberto_agora': outrosLazer.length > 0 ? outrosLazer[0] : false,
      'aceita_reserva': outrosLazer.length > 1 ? outrosLazer[1] : false,
      'com_beneficios': outrosLazer.length > 2 ? outrosLazer[2] : false,
      'pet_friendly': false,
      'opcoes_veganas': false,
      'opcoes_vegetarianas': false,
      'opcoes_sem_glutem': false,
      'opcoes_sem_lactose': false,
      'categoria': categoria,
      'regiao': <String>[],
    };
  }

  Future<void> _loadPostsFavoritos() async {
    if (!mounted) return;
    setState(() => _loadingPostsFavoritos = true);
    await _preferencesService.init();
    final list = await _estabelecimentosService.getPostsFavoritos();
    if (!mounted) return;
    final curtidas = <String, bool>{};
    final contador = <String, int>{};
    for (final p in list) {
      final id = p['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      curtidas[id] = p['user_has_liked'] == true;
      final c = p['likes_count'];
      contador[id] = c is int ? c : (int.tryParse(c?.toString() ?? '0') ?? 0);
    }
    setState(() {
      _postsFavoritos = list;
      _curtidasNovidades.clear();
      _curtidasNovidades.addAll(curtidas);
      _contadorCurtidasNovidades.clear();
      _contadorCurtidasNovidades.addAll(contador);
      _loadingPostsFavoritos = false;
    });
  }

  /// Lista de posts da aba novidades filtrada por tipo (todas / beneficios / eventos).
  List<Map<String, dynamic>> get _postsFavoritosFiltradosPorTipo {
    if (tipoNovidadeNovidades == 0) return _postsFavoritos;
    final cat = tipoNovidadeNovidades == 1 ? 'benefícios' : 'eventos';
    return _postsFavoritos
        .where((p) => (p['categoria']?.toString() ?? 'todas') == cat)
        .toList();
  }

  /// Extrai o id numérico do post a partir do id devolvido pela API.
  /// Suporta id composto "estab_123_post456" (retorna 456) ou id numérico.
  static int? _postIdNumericoFromApiId(dynamic id) {
    if (id == null) return null;
    if (id is int) return id;
    final s = id.toString().trim();
    if (s.isEmpty) return null;
    final direct = int.tryParse(s);
    if (direct != null) return direct;
    if (s.contains('_post')) {
      final afterPost = s.split('_post').last;
      return int.tryParse(afterPost);
    }
    return null;
  }

  /// Extrai o id do estabelecimento a partir do id composto "estab_123_post456" (retorna 123).
  /// Se o post tiver "estabelecimento_id" explícito, usar esse valor em vez do composto.
  static int? _estabIdFromPost(Map<String, dynamic> post) {
    final explicito = post['estabelecimento_id'];
    if (explicito != null) {
      if (explicito is int) return explicito;
      final n = int.tryParse(explicito.toString());
      if (n != null) return n;
    }
    final s = post['id']?.toString().trim() ?? '';
    if (s.isEmpty || !s.contains('_post')) return null;
    // Formato "estab_123_post456" -> partes ["estab", "123", "post456"]
    final partes = s.split('_');
    if (partes.length >= 2) return int.tryParse(partes[1]);
    return null;
  }

  /// Regista visualização do post na API (uma vez por post por sessão) — apenas em favoritos.
  /// Após registar, incrementa o contador local para a UI ficar dinâmica sem novo request.
  Future<void> _registarVisualizacaoSeNecessarioNovidades(Map<String, dynamic> post) async {
    final postId = post['id']?.toString() ?? '';
    if (postId.isEmpty) return;
    if (_postsViewedNovidades.contains(postId)) return;
    final estabIdInt = _estabIdFromPost(post);
    if (estabIdInt == null) return;
    _postsViewedNovidades.add(postId);
    final postIdInt = _postIdNumericoFromApiId(post['id']);
    if (postIdInt == null) return;
    await _estabelecimentosService.registarVisualizacaoPost(estabIdInt, postIdInt);
    if (!mounted) return;
    setState(() {
      final current = post['views_count'];
      final n = current is int ? current : (int.tryParse(current?.toString() ?? '0') ?? 0);
      post['views_count'] = n + 1;
    });
  }

  Future<void> _loadFavoritosLazer() async {
    if (!mounted) return;
    setState(() => _loadingFavoritosLazer = true);
    await _preferencesService.init();
    final lat = await _preferencesService.getUserLatitude();
    final lng = await _preferencesService.getUserLongitude();
    if (!mounted) return;
    final list = await _estabelecimentosService.buscaFavoritosFiltro(
      latitude: lat,
      longitude: lng,
      filtros: _buildFiltrosLazer(),
    );
    if (!mounted) return;
    setState(() {
      _favoritosLazer = list;
      _loadingFavoritosLazer = false;
    });
  }

  Future<void> _loadFavoritosGastronomia() async {
    if (!mounted) return;
    setState(() => _loadingFavoritosGastronomia = true);
    await _preferencesService.init();
    final lat = await _preferencesService.getUserLatitude();
    final lng = await _preferencesService.getUserLongitude();
    if (!mounted) return;
    final list = await _estabelecimentosService.buscaFavoritosFiltro(
      latitude: lat,
      longitude: lng,
      filtros: _buildFiltrosGastronomia(),
    );
    if (!mounted) return;
    setState(() {
      _favoritosGastronomia = list;
      _loadingFavoritosGastronomia = false;
    });
  }

  static bool _isNetworkUrl(String? path) {
    if (path == null || path.isEmpty) return false;
    final p = path.trim().toLowerCase();
    return p.startsWith('http://') || p.startsWith('https://');
  }

  Widget _buildEstabelecimentoImage(String? urlOrPath,
      {required double width, required double height}) {
    final path = urlOrPath?.trim();
    if (path == null || path.isEmpty) {
      return Image.asset(
        'assets/images/comercio.png',
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    }
    if (_isNetworkUrl(path)) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          'assets/images/comercio.png',
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Image.asset(
        'assets/images/comercio.png',
        width: width,
        height: height,
        fit: BoxFit.cover,
      ),
    );
  }

  /// Foto principal do estabelecimento (API: avatar = foto da empresa, tipo_foto 'principal').
  static String _avatarEstabelecimento(Map<String, dynamic> item) {
    return (item['avatar']?.toString() ?? '').trim();
  }

  /// Imagem do post: API devolve post_foto (avatar_url do post) ou img (imagem_url_1). Não usar avatar.
  static String? _imagemPost(Map<String, dynamic> item) {
    final pf = item['post_foto']?.toString().trim();
    if (pf != null && pf.isNotEmpty) return pf;
    final im = item['img']?.toString().trim();
    if (im != null && im.isNotEmpty) return im;
    return null;
  }

  /// Tempo relativo para exibição (ex.: "agora", "há 1h"). Quando "agora", exibir sem prefixo "·".
  static String _tempoRelativo(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return '—';
    String normalized = createdAt;
    if (createdAt.contains('-') && createdAt.contains(' ') && !createdAt.contains('T')) {
      normalized = createdAt.replaceFirst(' ', 'T');
    }
    DateTime? dt;
    if (normalized.contains('-') && normalized.contains('T')) {
      dt = DateTime.tryParse(normalized);
    }
    if (dt == null) {
      final ms = int.tryParse(createdAt);
      if (ms != null) dt = DateTime.fromMillisecondsSinceEpoch(ms);
    }
    if (dt == null) return createdAt;
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'agora';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'há ${diff.inHours}h';
    if (diff.inDays < 7) return 'há ${diff.inDays} dias';
    return 'há ${(diff.inDays / 7).floor()} sem';
  }

  /// Constrói o widget de descrição com título em negrito (primeira parte antes de \n\n) e texto normal.
  static Widget _buildDescricaoPost(String desc, {double fontSize = 12}) {
    final parts = desc.split('\n\n');
    if (parts.length >= 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            parts[0].trim(),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF212121),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            parts.sublist(1).join('\n\n').trim(),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF212121),
              height: 1.4,
            ),
          ),
        ],
      );
    }
    return Text(
      desc,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF212121),
        height: 1.4,
      ),
    );
  }

  /// Card de estabelecimento para as grids de favoritos (novidades, gastronomia, lazer).
  Widget _buildFavoritoCard(Map<String, dynamic> est) {
    final id = EstabelecimentosService.extrairEstabelecimentoId(est);
    final nome = est['nome']?.toString() ?? '';
    final morada = est['morada']?.toString() ?? '';
    final foto = est['foto_principal']?.toString();
    final abertoAgora = est['aberto_agora'] == true;
    return GestureDetector(
      onTap: () {
        if (id != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => EmpresaDetalhePage(id: id),
            ),
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _buildEstabelecimentoImage(
              foto,
              width: double.infinity,
              height: 90,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  nome,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              if (abertoAgora)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2ECC40),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          Text(
            morada,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF444444),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  // Método para obter ou criar animações para um post
  void _ensureAnimations(String postId) {
    if (!_animationControllers.containsKey(postId)) {
      final controller = AnimationController(
        duration: const Duration(milliseconds: 300),
        vsync: this,
      );

      final scaleAnimation = Tween<double>(
        begin: 1.0,
        end: 1.3,
      ).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.elasticOut,
      ));

      final rotationAnimation = Tween<double>(
        begin: 0.0,
        end: 0.1,
      ).animate(CurvedAnimation(
        parent: controller,
        curve: Curves.easeInOut,
      ));

      _animationControllers[postId] = controller;
      _scaleAnimations[postId] = scaleAnimation;
      _rotationAnimations[postId] = rotationAnimation;
    }
  }

  // Métodos para verificar se há filtros ativos
  bool _temFiltrosAtivosNovidades() {
    final categoriasSelecionadas =
        categoriaNovidades.where((cat) => cat != 0).toList();
    return tipoNovidadeNovidades > 0 ||
        categoriasSelecionadas.isNotEmpty ||
        outrosNovidades.any((outro) => outro);
  }

  bool _temFiltrosAtivosGastronomia() {
    final categoriasSelecionadas =
        categoriaGastronomia.where((cat) => cat != 0).toList();
    return tipoNovidadeGastronomia > 0 ||
        categoriasSelecionadas.isNotEmpty ||
        outrosGastronomia.any((outro) => outro);
  }

  bool _temFiltrosAtivosLazer() {
    final categoriasSelecionadas =
        categoriaLazer.where((cat) => cat != 0).toList();
    return tipoNovidadeLazer > 0 ||
        categoriasSelecionadas.isNotEmpty ||
        outrosLazer.any((outro) => outro);
  }

  // Métodos para obter texto das categorias selecionadas
  static String _formatCategoriaLabel(String raw) {
    final parts = raw.split(' ');
    final formatted = parts.map((part) {
      if (part.isEmpty) return part;
      final subParts = part.split('-').map((p) {
        if (p.isEmpty) return p;
        return p[0].toUpperCase() + p.substring(1);
      }).toList();
      return subParts.join('-');
    }).toList();
    return formatted.join(' ');
  }

  String _getCategoriasTexto(List<int> categorias, List<String> labels) {
    final categoriasReais = categorias.where((cat) => cat != 0).toList();
    if (categoriasReais.isEmpty) return '';
    final categoriasNomes = categoriasReais.map((cat) {
      if (cat < 0 || cat >= labels.length) return 'Desconhecida';
      return _formatCategoriaLabel(labels[cat]);
    }).toList();
    return categoriasNomes.join(', ');
  }

  String _getOutrosTexto(List<bool> outros) {
    final nomes = <String>[];
    for (var i = 0; i < outros.length && i < _outrosFiltrosNomes.length; i++) {
      if (outros[i]) {
        nomes.add(_formatCategoriaLabel(_outrosFiltrosNomes[i]));
      }
    }
    return nomes.join(', ');
  }

  String _getOutrosTextoLazer(List<bool> outros) {
    final nomes = <String>[];
    if (outros.isNotEmpty && outros[0]) {
      nomes.add(_formatCategoriaLabel(_outrosFiltrosNomes[0]));
    }
    if (outros.length > 2 && outros[2]) {
      nomes.add(_formatCategoriaLabel(_outrosFiltrosNomes[2]));
    }
    return nomes.join(', ');
  }

  String _getTipoNovidadeTexto(int tipo) {
    if (tipo <= 0 || tipo >= _tiposNovidadeNomes.length) return '';
    return _formatCategoriaLabel(_tiposNovidadeNomes[tipo]);
  }

  // Métodos para gerenciar curtidas (novidades: sincronizado com API)
  Future<void> _toggleCurtidaNovidades(String postId) async {
    _ensureAnimations(postId);
    _animationControllers[postId]!.forward().then((_) {
      _animationControllers[postId]!.reverse();
    });

    Map<String, dynamic>? post;
    for (final p in _postsFavoritos) {
      if ((p['id']?.toString() ?? '') == postId) {
        post = p;
        break;
      }
    }
    if (post == null) return;
    final estabIdInt = _estabIdFromPost(post);
    if (estabIdInt == null) return;
    final postIdInt = _postIdNumericoFromApiId(post['id']);
    if (postIdInt == null) return;

    final result = await _estabelecimentosService.toggleLikePost(estabIdInt, postIdInt);
    if (!mounted) return;
    if (result.success) {
      setState(() {
        _curtidasNovidades[postId] = result.liked;
        _contadorCurtidasNovidades[postId] = result.likesCount;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Não foi possível atualizar o like.')),
      );
    }
  }

  void _toggleCurtidaGastronomia(String nome) {
    setState(() {
      if (_curtidasGastronomia[nome] == true) {
        // Descurtir - diminui o contador
        _curtidasGastronomia[nome] = false;
        final currentCount = _contadorCurtidasGastronomia[nome] ?? 1;
        _contadorCurtidasGastronomia[nome] =
            currentCount > 0 ? currentCount - 1 : 0;
      } else {
        // Curtir - aumenta o contador
        _curtidasGastronomia[nome] = true;
        _contadorCurtidasGastronomia[nome] =
            (_contadorCurtidasGastronomia[nome] ?? 0) + 1;
      }
    });
  }

  void _toggleCurtidaLazer(String nome) {
    setState(() {
      if (_curtidasLazer[nome] == true) {
        // Descurtir - diminui o contador
        _curtidasLazer[nome] = false;
        final currentCount = _contadorCurtidasLazer[nome] ?? 1;
        _contadorCurtidasLazer[nome] = currentCount > 0 ? currentCount - 1 : 0;
      } else {
        // Curtir - aumenta o contador
        _curtidasLazer[nome] = true;
        _contadorCurtidasLazer[nome] = (_contadorCurtidasLazer[nome] ?? 0) + 1;
      }
    });
  }

  // Método para mostrar bottom sheet do post
  void _showPostBottomSheet(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildPostBottomSheet(item),
    );
  }

  // Widget do bottom sheet do post
  Widget _buildPostBottomSheet(Map<String, dynamic> item) {
    final tipo = (item['tipo'] as num?)?.toInt() ?? 1;
    final nome = (item['nome'] as String?) ?? '';
    final desc = (item['desc'] as String?) ?? '';
    final avatar = _avatarEstabelecimento(item);
    final hashtags = (item['hashtags'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList();
    final promocao = item['promocao'] as Map<String, dynamic>?;
    final img = _imagemPost(item);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle do bottom sheet
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Conteúdo baseado no tipo de post
          if (tipo == 1)
            _buildTipo1BottomSheet(
                item['id']?.toString() ?? '', nome, desc, avatar, img, hashtags)
          else if (tipo == 2)
            _buildTipo2BottomSheet(item['id']?.toString() ?? '', nome, desc, avatar,
                img, hashtags, promocao)
          else if (tipo == 3)
            _buildTipo3BottomSheet(
                item['id']?.toString() ?? '', nome, desc, avatar, hashtags)
          else
            _buildTipo1BottomSheet(
                item['id']?.toString() ?? '', nome, desc, avatar, img, hashtags)
        ],
      ),
    );
  }

  // Bottom sheet para tipo 1 (post com foto)
  Widget _buildTipo1BottomSheet(String postId, String nome, String desc,
      String avatar, String? img, List<String>? hashtags) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header do post
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildEstabelecimentoImage(avatar,
                    width: 50, height: 50),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2ECC40),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '· 1h',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Descrição (título em negrito + texto)
          _buildDescricaoPost(desc, fontSize: 16),
          const SizedBox(height: 16),

          // Imagem principal
          if (img != null && img.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: double.infinity,
                height: 200,
                child: _buildEstabelecimentoImage(img,
                    width: double.infinity, height: 200),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Ícone de visualizações
          Row(
            children: [
              const Icon(
                Icons.visibility,
                size: 16,
                color: Color(0xFF6A7278),
              ),
              const SizedBox(width: 6),
              Text(
                '490',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6A7278),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Bottom sheet para tipo 2 (post com foto e promoção)
  Widget _buildTipo2BottomSheet(
      String postId,
      String nome,
      String desc,
      String avatar,
      String? img,
      List<String>? hashtags,
      Map<String, dynamic>? promocao) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header do post
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildEstabelecimentoImage(avatar,
                    width: 50, height: 50),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2ECC40),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '· 1h',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Descrição (título em negrito + texto)
          _buildDescricaoPost(desc, fontSize: 16),
          const SizedBox(height: 12),

          // Hashtags
          if (hashtags != null && hashtags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: hashtags
                  .map((hashtag) => Text(
                        hashtag,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF888888),
                          fontWeight: FontWeight.w500,
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Imagem principal
          if (img != null && img.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: double.infinity,
                height: 200,
                child: _buildEstabelecimentoImage(img,
                    width: double.infinity, height: 200),
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Seção de promoção (caixa amarela)
          if (promocao != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFF9A825).withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF9A825),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        '!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${promocao['validade'] as String}. ${promocao['limite'] as String}. ${promocao['codigo'] as String}.',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFF9A825),
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Ícone de visualizações
          Row(
            children: [
              const Icon(
                Icons.visibility,
                size: 16,
                color: Color(0xFF6A7278),
              ),
              const SizedBox(width: 6),
              Text(
                '490',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6A7278),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Bottom sheet para tipo 3 (post só com texto)
  Widget _buildTipo3BottomSheet(String postId, String nome, String desc,
      String avatar, List<String>? hashtags) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header do post
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildEstabelecimentoImage(avatar,
                    width: 50, height: 50),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          nome,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF2ECC40),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '· 1h',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Descrição (título em negrito + texto)
          _buildDescricaoPost(desc, fontSize: 16),
          const SizedBox(height: 12),

          // Hashtags
          if (hashtags != null && hashtags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: hashtags
                  .map((hashtag) => Text(
                        hashtag,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF888888),
                          fontWeight: FontWeight.w500,
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 20),
          ],

          // Ícone de visualizações
          Row(
            children: [
              const Icon(
                Icons.visibility,
                size: 16,
                color: Color(0xFF6A7278),
              ),
              const SizedBox(width: 6),
              Text(
                '490',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF6A7278),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  final gastronomiaItems = [
    {
      'nome': 'Xizum',
      'desc': 'Culinária Oriental',
      'img': 'assets/images/vote_est_1.png',
    },
    {
      'nome': 'Osteria Policarpo',
      'desc': 'Culinária Italiana',
      'img': 'assets/images/vote_est_2.png',
    },
    {
      'nome': 'Pizzaria Lisboa',
      'desc': 'Culinária Italiana',
      'img': 'assets/images/vote_est_3.png',
    },
    {
      'nome': 'Cantina 67',
      'desc': 'Culinária Mexicana',
      'img': 'assets/images/vote_est_4.png',
    },
    {
      'nome': 'Naruto',
      'desc': 'Culinária Oriental',
      'img': 'assets/images/vote_est_5.png',
    },
    {
      'nome': 'Guacamole',
      'desc': 'Culinária Mexicana',
      'img': 'assets/images/vote_est_6.png',
    },
  ];

  final lazerCulturaItems = [
    {
      'nome': 'Cinema São Jorge',
      'desc': 'Cinema e Teatro',
      'img': 'assets/images/vote_est_1.png',
    },
    {
      'nome': 'Museu Nacional',
      'desc': 'Museus e Exposições',
      'img': 'assets/images/vote_est_2.png',
    },
    {
      'nome': 'Teatro Nacional',
      'desc': 'Teatro e Espetáculos',
      'img': 'assets/images/vote_est_3.png',
    },
    {
      'nome': 'Parque das Nações',
      'desc': 'Parques e Lazer',
      'img': 'assets/images/vote_est_4.png',
    },
    {
      'nome': 'Oceanário de Lisboa',
      'desc': 'Aquários e Zoológicos',
      'img': 'assets/images/vote_est_5.png',
    },
    {
      'nome': 'Centro Cultural',
      'desc': 'Centros Culturais',
      'img': 'assets/images/vote_est_6.png',
    },
  ];

  final items = [
    {
      'id': 'pizzaria_lisboa_post1',
      'nome': 'Pizzaria Lisboa',
      'img': 'assets/images/post1.jpg',
      'desc':
          'As nossas entradinhas mudaram! Agora o trio de molhos tem uma maior variedade, sem custo adicional. Venha visitar-nos!',
      'avatar': 'assets/images/vote_est_2.png',
      'tipo': 1, // Post com foto
    },
    {
      'id': 'pizzaria_lisboa_post2',
      'nome': 'Pizzaria Lisboa',
      'img': 'assets/images/post2.png',
      'desc':
          'Compre um almoço executivo durante 5 dias e ganhe um café expresso! Não é necessário reservar. Consulte as regras.',
      'avatar': 'assets/images/vote_est_2.png',
      'tipo': 2, // Post com foto e promoção
      'hashtags': ['#nível3', '#nível4', '#fidelidade'],
      'promocao': {
        'validade': 'Válido de 12/12/2024 a 12/02/2025',
        'limite': 'Limitado a 10 utilizações por cliente',
        'codigo': 'Forneça o código PASSAPORAQUI à chegada'
      }
    },
    {
      'id': 'pizzaria_lisboa_post3',
      'nome': 'Pizzaria Lisboa',
      'desc':
          'Dia 4 de março, a partir das 16 horas, música ao vivo com a banda Sherlock Holmes!',
      'avatar': 'assets/images/vote_est_2.png',
      'tipo': 3, // Post só com texto
      'hashtags': ['#evento'],
    },
    {
      'id': 'osteria_policarpo_post1',
      'nome': 'Osteria Policarpo',
      'img': 'assets/images/post1.jpg',
      'desc':
          'Novo menu de outono disponível! Sabores únicos da Toscana com ingredientes frescos da época.',
      'avatar': 'assets/images/vote_est_1.png',
      'tipo': 1, // Post com foto
    },
    {
      'id': 'osteria_policarpo_post2',
      'nome': 'Osteria Policarpo',
      'img': 'assets/images/post2.png',
      'desc':
          'Happy Hour especial: 50% de desconto em todos os vinhos italianos, das 18h às 20h!',
      'avatar': 'assets/images/vote_est_1.png',
      'tipo': 2, // Post com foto e promoção
      'hashtags': ['#happyhour', '#vinhos'],
      'promocao': {
        'validade': 'Válido até 31/12/2024',
        'limite': 'Limitado a 2 garrafas por mesa',
        'codigo': 'Mencione "HAPPYHOUR" ao fazer o pedido'
      }
    },
    {
      'id': 'osteria_policarpo_post3',
      'nome': 'Osteria Policarpo',
      'desc':
          'Reservas abertas para o jantar especial de Natal! Menu degustação com 6 pratos e harmonização de vinhos.',
      'avatar': 'assets/images/vote_est_1.png',
      'tipo': 3, // Post só com texto
      'hashtags': ['#natal', '#reservas'],
    },
    {
      'id': 'rota_66_post1',
      'nome': 'Rota 66',
      'desc':
          'Lorem ipsum dolor sit amet, consec tetur adipiscing elit, sed do eiusmod tempor incididunt ut labore.',
      'avatar': 'assets/images/vote_est_3.png',
      'tipo': 3, // Post só com texto (sem foto)
    },
    {
      'id': 'dom_pierre_post1',
      'nome': 'Dom Pierre',
      'img': 'assets/images/post2.png',
      'desc':
          'Nova coleção de vinhos franceses chegou! Degustação gratuita este fim de semana.',
      'avatar': 'assets/images/vote_est_4.png',
      'tipo': 1, // Post com foto
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(tabs.length, (i) {
                final selected = i == selectedTab;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: selected
                      ? Material(
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.10),
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                          child: ChoiceChip(
                            label: Text(
                              tabs[i],
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            selected: true,
                            selectedColor: Colors.white,
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            onSelected: (_) {
                              setState(() => selectedTab = i);
                              _loadForTab(i);
                            },
                            showCheckmark: false,
                          ),
                        )
                      : ChoiceChip(
                          label: Text(
                            tabs[i],
                            style: const TextStyle(
                              color: Color(0xFF6A7278),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          selected: false,
                          selectedColor: Colors.transparent,
                          backgroundColor: Color(0xFFf4f4f4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                            side: const BorderSide(color: Color(0xFF6A7278)),
                          ),
                          onSelected: (_) {
                            setState(() => selectedTab = i);
                            _loadForTab(i);
                          },
                          showCheckmark: false,
                        ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(context).viewPadding.bottom + 40,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 20),
              child: selectedTab == 1
                  ? SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: MediaQuery.of(context).viewPadding.bottom + 40,
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                                top: 8, left: 0, right: 0, bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton(
                                    onPressed: () async {
                                      final result =
                                          await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              FiltrosPageGastronomia(
                                            initialTipoNovidade:
                                                tipoNovidadeGastronomia,
                                            initialCategoria:
                                                categoriaGastronomia,
                                            initialOutros: outrosGastronomia,
                                          ),
                                        ),
                                      );
                                      if (result is Map &&
                                          result['limpar'] == true) {
                                        setState(() {
                                          filtrosAtivosGastronomia = false;
                                          tipoNovidadeGastronomia = 0;
                                          categoriaGastronomia = [];
                                          outrosGastronomia = [
                                            false,
                                            false,
                                            false
                                          ];
                                        });
                                        _loadFavoritosGastronomia();
                                      } else if (result is Map &&
                                          result['limpar'] == false) {
                                        setState(() {
                                          tipoNovidadeGastronomia =
                                              result['tipoNovidade'] ?? 0;
                                          categoriaGastronomia = List<int>.from(
                                              result['categoria'] ?? []);
                                          outrosGastronomia = List<bool>.from(
                                              result['outros'] ??
                                                  [false, false, false]);
                                          filtrosAtivosGastronomia =
                                              _temFiltrosAtivosGastronomia();
                                        });
                                        _loadFavoritosGastronomia();
                                      }
                                    },
                                    style: TextButton.styleFrom(
                                      backgroundColor: filtrosAtivosGastronomia
                                          ? Color(0xFFFFD600)
                                          : Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 2),
                                      elevation: 0,
                                      shadowColor: Colors.transparent,
                                      side: filtrosAtivosGastronomia
                                          ? BorderSide.none
                                          : const BorderSide(
                                              color: Color(0xFF6A7278)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          filtrosAtivosGastronomia
                                              ? 'filtros ativados'
                                              : 'filtrar',
                                          style: TextStyle(
                                            color: Color(0xFF23272A),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                            height: 1.1,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.arrow_drop_down,
                                            color: Colors.black),
                                      ],
                                    ),
                                  ),
                                ),
                                // Texto "exibindo: {categoria}"
                                if (filtrosAtivosGastronomia &&
                                    categoriaGastronomia.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'exibindo: ${_getCategoriasTexto(categoriaGastronomia, _categoriasGastronomiaNomes)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF444444),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                if (filtrosAtivosGastronomia &&
                                    outrosGastronomia.any((o) => o))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'outros: ${_getOutrosTexto(outrosGastronomia)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF444444),
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          _loadingFavoritosGastronomia
                              ? _buildSkeletonGrid()
                              : _favoritosGastronomia.isEmpty
                                  ? Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Text(
                                          'Sem favoritos para exibir.\nAdicione estabelecimentos aos favoritos no mapa ou na pesquisa.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ),
                                    )
                                  : GridView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 0, vertical: 0),
                                      itemCount: _favoritosGastronomia.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 16,
                                        crossAxisSpacing: 16,
                                        childAspectRatio: 0.85,
                                      ),
                                      itemBuilder: (context, i) =>
                                          _buildFavoritoCard(_favoritosGastronomia[i]),
                                    ),
                        ],
                      ),
                    )
                  : selectedTab == 2
                      ? SingleChildScrollView(
                          padding: EdgeInsets.only(
                            bottom:
                                MediaQuery.of(context).viewPadding.bottom + 40,
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                    top: 8, left: 0, right: 0, bottom: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton(
                                        onPressed: () async {
                                          final result =
                                              await Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  FiltrosPageLazerCultura(
                                                initialTipoNovidade:
                                                    tipoNovidadeLazer,
                                                initialCategoria:
                                                    categoriaLazer,
                                                initialOutros: outrosLazer,
                                              ),
                                            ),
                                          );
                                          if (result is Map &&
                                              result['limpar'] == true) {
                                            setState(() {
                                              filtrosAtivosLazer = false;
                                              tipoNovidadeLazer = 0;
                                              categoriaLazer = [];
                                              outrosLazer = [
                                                false,
                                                false,
                                                false
                                              ];
                                            });
                                            _loadFavoritosLazer();
                                          } else if (result is Map &&
                                              result['limpar'] == false) {
                                            setState(() {
                                              tipoNovidadeLazer =
                                                  result['tipoNovidade'] ?? 0;
                                              categoriaLazer = List<int>.from(
                                                  result['categoria'] ?? []);
                                              outrosLazer = List<bool>.from(
                                                  result['outros'] ??
                                                      [false, false, false]);
                                              filtrosAtivosLazer =
                                                  _temFiltrosAtivosLazer();
                                            });
                                            _loadFavoritosLazer();
                                          }
                                        },
                                        style: TextButton.styleFrom(
                                          backgroundColor: filtrosAtivosLazer
                                              ? Color(0xFFFFD600)
                                              : Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 2),
                                          elevation: 0,
                                          shadowColor: Colors.transparent,
                                          side: filtrosAtivosLazer
                                              ? BorderSide.none
                                              : const BorderSide(
                                                  color: Color(0xFF6A7278)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              filtrosAtivosLazer
                                                  ? 'filtros ativados'
                                                  : 'filtrar',
                                              style: TextStyle(
                                                color: Color(0xFF23272A),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                height: 1.1,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(Icons.arrow_drop_down,
                                                color: Colors.black),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Texto "exibindo: {categoria}"
                                    if (filtrosAtivosLazer &&
                                        categoriaLazer.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          'exibindo: ${_getCategoriasTexto(categoriaLazer, _categoriasLazerNomes)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF444444),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    if (filtrosAtivosLazer &&
                                        (outrosLazer.isNotEmpty &&
                                            (outrosLazer[0] ||
                                                (outrosLazer.length > 2 &&
                                                    outrosLazer[2]))))
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          'outros: ${_getOutrosTextoLazer(outrosLazer)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF444444),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              _loadingFavoritosLazer
                                  ? _buildSkeletonGrid()
                                  : _favoritosLazer.isEmpty
                                      ? Center(
                                          child: Padding(
                                            padding: const EdgeInsets.all(24),
                                            child: Text(
                                              'Sem favoritos para exibir.\nAdicione estabelecimentos aos favoritos no mapa ou na pesquisa.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                        )
                                      : GridView.builder(
                                          shrinkWrap: true,
                                          physics: const NeverScrollableScrollPhysics(),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 0, vertical: 0),
                                          itemCount: _favoritosLazer.length,
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            mainAxisSpacing: 16,
                                            crossAxisSpacing: 16,
                                            childAspectRatio: 0.85,
                                          ),
                                          itemBuilder: (context, i) =>
                                              _buildFavoritoCard(_favoritosLazer[i]),
                                        ),
                            ],
                          ),
                        )
                      : _loadingPostsFavoritos
                          ? _buildSkeletonNovidades()
                          : _postsFavoritosFiltradosPorTipo.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(
                                      'Nenhum post nos estabelecimentos favoritos.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: EdgeInsets.only(
                                    bottom: MediaQuery.of(context)
                                            .viewPadding
                                            .bottom +
                                        40,
                                  ),
                                  itemCount: _postsFavoritosFiltradosPorTipo.length + 1,
                                  separatorBuilder: (context, i) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, i) {
                                    if (i == 0) {
                              return Padding(
                                padding:
                                    const EdgeInsets.only(top: 8, bottom: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton(
                                        onPressed: () async {
                                          final result =
                                              await Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => FiltrosPage(
                                                initialTipoNovidade:
                                                    tipoNovidadeNovidades,
                                                initialCategoria:
                                                    categoriaNovidades,
                                                initialOutros: outrosNovidades,
                                              ),
                                            ),
                                          );
                                          if (result is Map &&
                                              result['limpar'] == true) {
                                            setState(() {
                                              filtrosAtivosNovidades = false;
                                              tipoNovidadeNovidades = 0;
                                              categoriaNovidades = [];
                                              outrosNovidades = [
                                                false,
                                                false,
                                                false
                                              ];
                                            });
                                            _loadPostsFavoritos();
                                          } else if (result is Map &&
                                              result['limpar'] == false) {
                                            setState(() {
                                              tipoNovidadeNovidades =
                                                  result['tipoNovidade'] ?? 0;
                                              categoriaNovidades =
                                                  List<int>.from(
                                                      result['categoria'] ??
                                                          []);
                                              outrosNovidades = List<bool>.from(
                                                  result['outros'] ??
                                                      [false, false, false]);
                                              filtrosAtivosNovidades =
                                                  _temFiltrosAtivosNovidades();
                                            });
                                            _loadPostsFavoritos();
                                          }
                                        },
                                        style: TextButton.styleFrom(
                                          backgroundColor:
                                              filtrosAtivosNovidades
                                                  ? Color(0xFFFFD600)
                                                  : Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 2),
                                          elevation: 0,
                                          shadowColor: Colors.transparent,
                                          side: filtrosAtivosNovidades
                                              ? BorderSide.none
                                              : const BorderSide(
                                                  color: Color(0xFF6A7278)),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              filtrosAtivosNovidades
                                                  ? 'filtros ativados'
                                                  : 'filtrar',
                                              style: TextStyle(
                                                color: Color(0xFF23272A),
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                height: 1.1,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(Icons.arrow_drop_down,
                                                color: Colors.black),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Texto "exibindo: {categoria}"
                                    if (filtrosAtivosNovidades &&
                                        tipoNovidadeNovidades > 0)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          'tipo: ${_getTipoNovidadeTexto(tipoNovidadeNovidades)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF444444),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    if (filtrosAtivosNovidades &&
                                        categoriaNovidades.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          'exibindo: ${_getCategoriasTexto(categoriaNovidades, _categoriasGastronomiaNomes)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF444444),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    if (filtrosAtivosNovidades &&
                                        outrosNovidades.any((o) => o))
                                      Padding(
                                        padding: const EdgeInsets.only(top: 6),
                                        child: Text(
                                          'outros: ${_getOutrosTexto(outrosNovidades)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Color(0xFF444444),
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }
                                            final item = _postsFavoritosFiltradosPorTipo[i - 1];
                                            final postIdStr = item['id']?.toString() ?? '';
                            WidgetsBinding.instance.addPostFrameCallback((_) => _registarVisualizacaoSeNecessarioNovidades(item));
                            final tipo = (item['tipo'] as num?)?.toInt() ?? 1;
                            final postImg = _imagemPost(item);
                            final desc = (item['desc'] as String?) ?? '';
                            final tempoStr = _tempoRelativo(item['created_at']?.toString());
                            final tempoDisplay = tempoStr == 'agora' ? 'agora' : '· $tempoStr';
                            final viewsCount = item['views_count'];
                            final visualizacoes = viewsCount is int ? viewsCount : (int.tryParse(viewsCount?.toString() ?? '0') ?? 0);

                            return GestureDetector(
                              onTap: () => _showPostBottomSheet(item),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Header do post
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const EmpresaDetalhePage(),
                                            ),
                                          );
                                        },
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            width: 26,
                                            height: 26,
                                            color: Colors.grey[200],
                                            child: _buildEstabelecimentoImage(
                                              _avatarEstabelecimento(item),
                                              width: 26,
                                              height: 26,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              const SizedBox(height: 13),
                                              GestureDetector(
                                                onTap: () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const EmpresaDetalhePage(),
                                                    ),
                                                  );
                                                },
                                                child: Text(
                                                  (item['nome'] as String?) ?? '',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF2ECC40),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                tempoDisplay,
                                                style: TextStyle(
                                                  color: Colors.grey[500],
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),

                                  // Conteúdo do post (título em negrito + texto, depois hashtags)
                                  if (tipo == 1 || tipo == 2) ...[
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildDescricaoPost(desc, fontSize: 12),
                                        ),
                                        if (postImg != null) ...[
                                          const SizedBox(width: 8),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: _buildEstabelecimentoImage(
                                              postImg,
                                              width: 52,
                                              height: 52,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ] else ...[
                                    _buildDescricaoPost(desc, fontSize: 12),
                                  ],
                                  if (item['hashtags'] != null) ...[
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 4,
                                      children: List<String>.from(
                                              item['hashtags'] as List<dynamic>)
                                          .map((hashtag) => Text(
                                                hashtag,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Color(0xFF888888),
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ],

                                  const SizedBox(height: 3),

                                  // Botão de curtir e contador
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          _toggleCurtidaNovidades(postIdStr);
                                        },
                                        child: AnimatedBuilder(
                                          animation: _scaleAnimations[
                                                  postIdStr] ??
                                              const AlwaysStoppedAnimation(1.0),
                                          builder: (context, child) {
                                            final scaleAnimation =
                                                _scaleAnimations[postIdStr];
                                            final rotationAnimation =
                                                _rotationAnimations[postIdStr];

                                            return Transform.scale(
                                              scale:
                                                  scaleAnimation?.value ?? 1.0,
                                              child: Transform.rotate(
                                                angle:
                                                    rotationAnimation?.value ??
                                                        0.0,
                                                child: Icon(
                                                  _curtidasNovidades[postIdStr] == true
                                                      ? Icons.thumb_up
                                                      : Icons.thumb_up_outlined,
                                                  size: 16,
                                                  color: _curtidasNovidades[postIdStr] == true
                                                      ? const Color(0xFFFFD600)
                                                      : const Color(0xFFB0B0B0),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${_contadorCurtidasNovidades[postIdStr] ?? 0}',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: _curtidasNovidades[postIdStr] == true
                                              ? const Color(0xFFFFD600)
                                              : const Color(0xFF444444),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      const Icon(Icons.visibility,
                                          size: 14, color: Color(0xFFB0B0B0)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$visualizacoes',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: Color(0xFF444444),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ),
        ),
      ],
    );
  }
}
