import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carris_passageiro/api/categorias_service.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/onboarding_search_places_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/home/pages/gerente_ativo_detalhe_page.dart';
import 'package:carris_passageiro/home/pages/home_page.dart';
import 'novo_estabelecimento_page.dart';

class EncontrarEstabelecimentoPage extends StatefulWidget {
  const EncontrarEstabelecimentoPage({Key? key}) : super(key: key);

  @override
  State<EncontrarEstabelecimentoPage> createState() =>
      _EncontrarEstabelecimentoPageState();
}

class _EncontrarEstabelecimentoPageState
    extends State<EncontrarEstabelecimentoPage> with WidgetsBindingObserver {
  int? _categoriaSelecionada;
  List<Map<String, dynamic>> _categorias = [];
  bool _carregandoCategorias = true;
  bool _categoriasCarregando = true;
  String? _categoriasErro;
  final GlobalKey _categoriaFieldKey = GlobalKey();
  OverlayEntry? _categoriaMenuEntry;
  final ScrollController _categoriasScrollController = ScrollController();
  final TextEditingController moradaController = TextEditingController();
  final FocusNode _moradaFocusNode = FocusNode();
  final GlobalKey _keySecaoMorada = GlobalKey();
  late PreferencesService _preferencesService;
  late OnboardingSearchPlacesService _searchPlacesService;
  late EstabelecimentosService _estabelecimentosService;
  late OnboardingService _onboardingService;
  final ScrollController _sugestoesScrollController = ScrollController();
  Timer? _debounceTimer;
  int _sugestoesRequestId = 0;
  bool _carregandoSugestoes = false;
  List<Map<String, dynamic>> _sugestoesMorada = [];
  bool _ignorarProximaMudancaMorada = false;
  String _ultimoTextoMorada = '';
  String _ultimoEnderecoConfirmado = '';
  bool _carregandoMorada = false;
  bool _moradaNaoExiste = false;
  static const _minSearchChars = 1;
  static const _minMoradaChars = 5;
  static const Duration _debounceDuration = Duration(milliseconds: 350);
  bool showSearchResult = false;
  bool establishmentExists = false; // true = já existe, false = já tem gerente
  Map<String, dynamic>? _estabelecimentoExistente;
  int? _estabelecimentoExistenteId;
  List<Map<String, dynamic>> _estabelecimentosEncontrados = [];
  bool _verificandoGerente = false;
  /// Última sugestão selecionada (OpenMaps) com coordenadas para passar ao criar estabelecimento
  Map<String, dynamic>? _ultimaSugestaoComCoords;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _preferencesService = PreferencesService();
    _searchPlacesService = OnboardingSearchPlacesService(_preferencesService);
    _estabelecimentosService = EstabelecimentosService(_preferencesService);
    _onboardingService = OnboardingService(_preferencesService);
    _loadCategorias();
    moradaController.addListener(_onMoradaChanged);
    _moradaFocusNode.addListener(_onMoradaFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _moradaFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _removeCategoriasMenu();
    _debounceTimer?.cancel();
    moradaController.removeListener(_onMoradaChanged);
    _moradaFocusNode.removeListener(_onMoradaFocusChanged);
    _categoriasScrollController.dispose();
    _sugestoesScrollController.dispose();
    moradaController.dispose();
    _moradaFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final bottomInset =
        WidgetsBinding.instance.platformDispatcher.views.first.viewInsets.bottom;
    if (bottomInset == 0) {
      _removeCategoriasMenu();
    }
  }

  /// Fluxo idêntico ao da indicação: OpenMaps primeiro para coords, depois verificar no banco.
  Future<void> _verificarMorada() async {
    FocusScope.of(context).unfocus();
    final endereco = moradaController.text.trim();
    final moradaQuery = _extractMoradaQuery(endereco);
    _debounceTimer?.cancel();
    _sugestoesRequestId++;
    if (endereco.isEmpty || moradaQuery.length < _minSearchChars) {
      return;
    }
    if (moradaQuery.length < _minMoradaChars) {
      setState(() {
        _carregandoMorada = false;
        _moradaNaoExiste = true;
      });
      return;
    }
    final categoriaId = _categoriaSelecionada;
    if (categoriaId == null) return;

    setState(() {
      _carregandoMorada = true;
      _carregandoSugestoes = false;
      _sugestoesMorada = [];
      _moradaNaoExiste = false;
    });

    // 1. OpenMaps primeiro para coordenadas (como na indicação)
    Map<String, dynamic>? coordenadaOpenMapsItem;
    final sugestoesOpenMaps = await _searchPlacesService.buscarSugestoesOpenMaps(
      moradaQuery: moradaQuery,
      limit: 5,
    );
    if (mounted && sugestoesOpenMaps.isNotEmpty) {
      final primeiro = _normalizeEstabelecimento(sugestoesOpenMaps.first);
      final lat = primeiro['lat'] ?? primeiro['latitude'];
      final lon = primeiro['lon'] ?? primeiro['longitude'];
      if (lat != null && lon != null) {
        coordenadaOpenMapsItem = primeiro;
      }
    }
    await _verificarMoradaNoBanco(
      endereco: endereco,
      coordenadaOpenMaps: coordenadaOpenMapsItem,
      jaValidadoOpenMaps: false,
    );
  }

  /// Verifica se o endereço existe no banco. Se sim: mostra resultado. Se não: valida OpenMaps e navega para novo.
  void _navegarParaNovoEstabelecimento({
    required String moradaCompleta,
    required int categoriaId,
    Map<String, dynamic>? coordsItem,
  }) {
    final dadosIniciais = <String, dynamic>{
      'morada': moradaCompleta,
      'categoria_id': categoriaId,
    };
    for (final c in _categorias) {
      if ((c['id'] ?? 0) == categoriaId && (c['nome'] ?? '').toString().isNotEmpty) {
        dadosIniciais['categoria_nome'] = c['nome'].toString();
        break;
      }
    }
    if (coordsItem != null) {
      final lat = coordsItem['latitude'] ?? coordsItem['lat'];
      final lng = coordsItem['longitude'] ?? coordsItem['lon'];
      if (lat != null) dadosIniciais['latitude'] = lat is num ? lat.toDouble() : double.tryParse(lat.toString());
      if (lng != null) dadosIniciais['longitude'] = lng is num ? lng.toDouble() : double.tryParse(lng.toString());
      final dn = coordsItem['display_name']?.toString();
      if (dn != null && dn.isNotEmpty) dadosIniciais['display_name'] = dn;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NovoEstabelecimentoPage(
          dadosIniciais: dadosIniciais,
        ),
      ),
    );
  }

  Future<void> _verificarMoradaNoBanco({
    required String endereco,
    Map<String, dynamic>? coordenadaOpenMaps,
    bool jaValidadoOpenMaps = false,
  }) async {
    final categoriaId = _categoriaSelecionada;
    final moradaQuery = _extractMoradaQuery(endereco);

    if (categoriaId == null) {
      if (mounted) setState(() => _carregandoMorada = false);
      return;
    }

    var resultados = await _estabelecimentosService.buscarPorMorada(
      moradaQuery: moradaQuery,
      categoriaId: categoriaId,
      limit: 50,
    );
    // Fallback 1: query com várias palavras → tentar só a primeira
    if (resultados.isEmpty && moradaQuery.contains(' ')) {
      final primeira = moradaQuery.split(' ').first.trim();
      if (primeira.length >= _minMoradaChars) {
        resultados = await _estabelecimentosService.buscarPorMorada(
          moradaQuery: primeira,
          categoriaId: categoriaId,
          limit: 50,
        );
      }
    }
    // Fallback 2: OpenMaps "6, Avenida X" — tentar tipo de via (Avenida, Rua, etc)
    if (resultados.isEmpty) {
      for (final termo in _extrairTermosFallback(endereco)) {
        resultados = await _estabelecimentosService.buscarPorMorada(
          moradaQuery: termo,
          categoriaId: categoriaId,
          limit: 50,
        );
        if (resultados.isNotEmpty) break;
      }
    }
    final normalizados = resultados.map(_normalizeEstabelecimento).toList();

    if (!mounted) return;
    setState(() => _carregandoMorada = false);

    if (normalizados.isNotEmpty) {
      FocusScope.of(context).unfocus();
      final id = EstabelecimentosService.extrairEstabelecimentoId(normalizados.first);
      setState(() {
        showSearchResult = true;
        establishmentExists = true;
        _estabelecimentoExistente = normalizados.first;
        _estabelecimentoExistenteId = id;
        _estabelecimentosEncontrados = List.from(normalizados);
        _ultimoEnderecoConfirmado = endereco;
        _moradaNaoExiste = false;
      });
      return;
    }

    if (jaValidadoOpenMaps) {
      setState(() => _moradaNaoExiste = false);
      _navegarParaNovoEstabelecimento(
        moradaCompleta: endereco,
        categoriaId: categoriaId,
        coordsItem: coordenadaOpenMaps,
      );
      return;
    }

    if (moradaQuery.length < _minMoradaChars) {
      setState(() => _moradaNaoExiste = true);
      return;
    }

    final sugestoesOpenMaps = await _searchPlacesService.buscarSugestoesOpenMaps(
      moradaQuery: moradaQuery,
      limit: 5,
    );
    if (!mounted) return;
    if (sugestoesOpenMaps.isEmpty) {
      setState(() => _moradaNaoExiste = true);
      return;
    }
    final primeiro = _normalizeEstabelecimento(sugestoesOpenMaps.first);
    final coordsItem = (primeiro['lat'] != null || primeiro['lon'] != null) ? primeiro : coordenadaOpenMaps;
    _navegarParaNovoEstabelecimento(
      moradaCompleta: endereco,
      categoriaId: categoriaId,
      coordsItem: coordsItem,
    );
  }

  void _scrollToSecaoMorada() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keySecaoMorada.currentContext;

      if (mounted && ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  /// Extrai termo de busca para a API. OpenMaps pode devolver "6, Avenida D. Manuel I, ..."
  /// ou "Avenida da Liberdade, Lisboa, Portugal" — prioriza parte com tipo de via (Avenida, Rua, etc).
  String _extractMoradaQuery(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    const vias = ['Avenida', 'Rua', 'Largo', 'Praça', 'Travessa', 'Calçada', 'Alameda', 'Avenidas', 'Ruas'];
    final lower = trimmed.toLowerCase();
    for (final via in vias) {
      final idx = lower.indexOf(via.toLowerCase());
      if (idx >= 0) {
        // Da via até à próxima vírgula (ou fim)
        final afterVia = trimmed.substring(idx);
        final nextComma = afterVia.indexOf(',');
        final part = nextComma > 0 ? afterVia.substring(0, nextComma).trim() : afterVia.trim();
        if (part.length >= _minMoradaChars) return part;
        // Se curto, devolver pelo menos a via (ex: "Avenida")
        if (via.length >= _minMoradaChars) return via;
      }
    }
    // Fallback: parte antes da primeira vírgula
    final firstComma = trimmed.indexOf(',');
    if (firstComma <= 0) return trimmed;
    return trimmed.substring(0, firstComma).trim();
  }

  /// Termos de fallback para buscar quando a query principal não encontra resultados.
  List<String> _extrairTermosFallback(String endereco) {
    final termos = <String>[];
    const vias = ['Avenida', 'Rua', 'Largo', 'Praça', 'Travessa', 'Calçada'];
    final lower = endereco.toLowerCase();
    for (final via in vias) {
      if (lower.contains(via.toLowerCase()) && via.length >= _minMoradaChars) {
        termos.add(via);
      }
    }
    return termos;
  }

  Map<String, dynamic> _normalizeEstabelecimento(Map<String, dynamic> item) {
    final nome = item['nome']?.toString() ?? '';
    final morada = (item['morada'] ??
            item['display_name'] ??
            item['endereco'] ??
            item['address'] ??
            item['endereco_completo'] ??
            item['morada_completa'] ??
            '')
        .toString();
    final ehEnderecoOpenMaps = item['eh_endereco_openmaps'] == true;
    final displayName = ehEnderecoOpenMaps
        ? morada
        : ((nome.isNotEmpty && morada.isNotEmpty)
            ? '$nome — $morada'
            : (morada.isNotEmpty ? morada : nome));
    final foto = (item['foto_principal'] ??
            item['foto_url'] ??
            item['foto'] ??
            item['imagem'] ??
            '')
        .toString();
    final ratingVal = item['rating'] ?? item['nota'];
    final reviewsVal = item['reviews'] ?? item['qnt_avaliacoes'];
    final latVal = item['latitude'] ?? item['lat'];
    final lngVal = item['longitude'] ?? item['lon'];
    final lat = latVal != null ? (latVal is num ? latVal.toDouble() : double.tryParse(latVal.toString())) : null;
    final lng = lngVal != null ? (lngVal is num ? lngVal.toDouble() : double.tryParse(lngVal.toString())) : null;
    return {
      'id': item['id'] ?? item['estabelecimento_id'] ?? item['empresa_id'],
      'morada': morada,
      'display_name': displayName,
      'nome': nome,
      'foto_principal': foto,
      'rating': ratingVal,
      'reviews': reviewsVal,
      if (lat != null) 'latitude': lat,
      if (lng != null) 'longitude': lng,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lon': lng,
      if (item['address'] is Map) 'address': item['address'],
    };
  }

  void _onMoradaFocusChanged() {
    if (_moradaFocusNode.hasFocus) {
      _scrollToSecaoMorada();
      if (!_carregandoSugestoes &&
          _sugestoesMorada.isEmpty &&
          moradaController.text.trim().length >= _minSearchChars) {
        _onMoradaChanged();
      }
    } else {
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted && !_moradaFocusNode.hasFocus && !showSearchResult) {
          setState(() => _sugestoesMorada = []);
        }
      });
    }
  }

  void _onMoradaChanged() {
    if (_ignorarProximaMudancaMorada) {
      _ignorarProximaMudancaMorada = false;
      return;
    }
    final currentText = moradaController.text.trim();
    if (currentText == _ultimoTextoMorada) {
      return;
    }
    _ultimoTextoMorada = currentText;
    if (showSearchResult && currentText == _ultimoEnderecoConfirmado) {
      return;
    }
    if (showSearchResult || _moradaNaoExiste) {
      setState(() {
        showSearchResult = false;
        _estabelecimentoExistente = null;
        _estabelecimentoExistenteId = null;
        _moradaNaoExiste = false;
      });
    }
    _debounceTimer?.cancel();
    if (currentText.length < _minSearchChars) {
      if (mounted) {
        setState(() {
          _carregandoSugestoes = false;
          _sugestoesMorada = [];
          _ultimaSugestaoComCoords = null;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _carregandoSugestoes = true;
        _sugestoesMorada = [];
        _ultimaSugestaoComCoords = null;
      });
    }
    _debounceTimer = Timer(_debounceDuration, () async {
      final query = moradaController.text.trim();
      final moradaQuery = _extractMoradaQuery(query);
      if (moradaQuery.length < _minSearchChars) {
        if (mounted) setState(() => _carregandoSugestoes = false);
        return;
      }
      final requestId = ++_sugestoesRequestId;
      try {
        final sugestoesOpenMaps =
            await _searchPlacesService.buscarSugestoesOpenMaps(
          moradaQuery: moradaQuery,
          limit: 10,
        );
        if (!mounted || requestId != _sugestoesRequestId) return;
        if (moradaController.text.trim() != query) return;
        final sugestoes =
            sugestoesOpenMaps.map(_normalizeEstabelecimento).toList();
        setState(() {
          _carregandoSugestoes = false;
          _sugestoesMorada = sugestoes;
        });
        if (sugestoes.isNotEmpty) _scrollToSecaoMorada();
      } catch (e) {
        if (mounted) {
          setState(() {
            _carregandoSugestoes = false;
            _sugestoesMorada = [];
          });
        }
      }
    });
  }

  void _selecionarSugestao(Map<String, dynamic> item) {
    final displayName = item['display_name'] as String? ?? '';
    final morada = item['morada'] as String? ?? '';
    final selected = morada.isNotEmpty ? morada : displayName;
    final lat = item['latitude'] ?? item['lat'];
    final lon = item['longitude'] ?? item['lon'];
    FocusScope.of(context).unfocus();
    _debounceTimer?.cancel();
    _ignorarProximaMudancaMorada = true;
    moradaController.text = selected;
    _ultimoTextoMorada = selected;
    final coordsItem = (lat != null || lon != null) ? Map<String, dynamic>.from(item) : null;
    setState(() {
      _carregandoSugestoes = false;
      _sugestoesMorada = [];
      _carregandoMorada = true;
      _ultimaSugestaoComCoords = coordsItem;
    });
    final categoriaId = _categoriaSelecionada;
    if (categoriaId != null) {
      _verificarMoradaNoBanco(
        endereco: selected,
        coordenadaOpenMaps: coordsItem,
        jaValidadoOpenMaps: true,
      );
    } else {
      setState(() => _carregandoMorada = false);
    }
  }

  Widget _buildSugestaoItem(BuildContext context, Map<String, dynamic> item) {
    final displayName = item['display_name'] as String? ?? '';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selecionarSugestao(item),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4C2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: Color(0xFF6A7278),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  displayName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F252C),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholderImagemEstabelecimento() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEDEDED),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.storefront,
        size: 24,
        color: Color(0xFF9E9E9E),
      ),
    );
  }

  Widget _buildImagemEstabelecimento(String? fotoUrl) {
    if (fotoUrl == null ||
        fotoUrl.isEmpty ||
        !fotoUrl.toLowerCase().startsWith('http')) {
      return _buildPlaceholderImagemEstabelecimento();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        fotoUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholderImagemEstabelecimento(),
      ),
    );
  }

  Widget _buildStars(double rating) {
    final fullStars = rating.floor().clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < fullStars) {
          return const Icon(Icons.star,
              size: 16, color: Color(0xFFFFD600));
        }
        return const Icon(Icons.star_border,
            size: 16, color: Color(0xFF1F252C));
      }),
    );
  }

  void _removeCategoriasMenu() {
    _categoriaMenuEntry?.remove();
    _categoriaMenuEntry = null;
  }

  void _openHomeTab(int index) async {
    await _preferencesService.init();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => HomePage(
          preferencesService: _preferencesService,
          initialTabIndex: index,
        ),
      ),
      (route) => false,
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE0E0E0), width: 1),
        ),
      ),
      height: 64,
      child: SafeArea(
        top: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                GestureDetector(
                  onTap: () => _openHomeTab(0),
                  behavior: HitTestBehavior.opaque,
                  child: SvgPicture.asset(
                    'assets/icons/menu_jogo.svg',
                    width: 22,
                    height: 22,
                    color: Colors.black,
                  ),
                ),
                GestureDetector(
                  onTap: () => _openHomeTab(1),
                  behavior: HitTestBehavior.opaque,
                  child: SvgPicture.asset(
                    'assets/icons/menu_favoritos.svg',
                    width: 22,
                    height: 22,
                    color: Colors.black,
                  ),
                ),
                GestureDetector(
                  onTap: () => _openHomeTab(2),
                  behavior: HitTestBehavior.opaque,
                  child: SvgPicture.asset(
                    'assets/icons/menu_mapas.svg',
                    width: 22,
                    height: 22,
                    color: Colors.black,
                  ),
                ),
                GestureDetector(
                  onTap: () => _openHomeTab(3),
                  behavior: HitTestBehavior.opaque,
                  child: SvgPicture.asset(
                    'assets/icons/menu_checkin.svg',
                    width: 22,
                    height: 22,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCategoriasMenu() {
    if (_carregandoCategorias || _categoriasCarregando || _categoriasErro != null) {
      return;
    }
    if (_categoriaMenuEntry != null) {
      _removeCategoriasMenu();
      return;
    }
    final fieldContext = _categoriaFieldKey.currentContext;
    if (fieldContext == null) return;
    final renderBox = fieldContext.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (renderBox == null || overlay == null) return;

    final fieldOffset = renderBox.localToGlobal(Offset.zero, ancestor: overlay);
    final fieldSize = renderBox.size;
    const menuMaxHeight = 300.0;
    final left = fieldOffset.dx;
    final top = fieldOffset.dy;
    final availableAbove =
        (top - 100).clamp(0.0, menuMaxHeight).toDouble();
    final menuHeight = availableAbove > 0 ? availableAbove : menuMaxHeight;

    const menuGap = 8.0;
    final menuTop =
        (top - menuHeight - menuGap).clamp(0.0, top).toDouble();

    _categoriaMenuEntry = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeCategoriasMenu,
              ),
            ),
            Positioned(
              left: left,
              top: menuTop,
              width: fieldSize.width,
              height: menuHeight,
              child: Material(
                color: Colors.transparent,
                elevation: 6,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF9E9E9E)),
                  ),
                  child: Scrollbar(
                    controller: _categoriasScrollController,
                    thumbVisibility: true,
                    thickness: 3,
                    radius: const Radius.circular(6),
                    child: ListView.builder(
                      controller: _categoriasScrollController,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: _categorias.length,
                      itemBuilder: (context, index) {
                        final item = _categorias[index];
                        final id = item['id'] as int?;
                        final nome = item['nome'] as String? ?? '';
                        if (id == null) return const SizedBox.shrink();
                        return InkWell(
                          onTap: () {
                            setState(() {
                              _categoriaSelecionada = id;
                            });
                            _removeCategoriasMenu();
                            _moradaFocusNode.requestFocus();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Text(
                              nome,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_categoriaMenuEntry!);
  }

  Future<void> _loadCategorias() async {
    final prefs = PreferencesService();
    await prefs.init();
    final service = CategoriasService(prefs);
    final result = await service.getCategoriasEstabelecimento();
    if (!mounted) return;
    setState(() {
      _carregandoCategorias = false;
      _categoriasCarregando = false;
      if (result.success) {
        _categorias = result.categorias
            .map((cat) => {
                  'id': cat.id,
                  'nome': cat.nome,
                  'slug': cat.slug,
                  'tipo': cat.tipo,
                })
            .toList();
        _categoriasErro = null;
      } else {
        _categorias = [];
        _categoriasErro = result.errorMessage ?? 'Erro ao carregar categorias';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final showResultNav = showSearchResult;
    return Scaffold(
      backgroundColor: const Color(0xFFd8dcd8),
      resizeToAvoidBottomInset: true,
      extendBodyBehindAppBar: true,
      bottomNavigationBar: showResultNav ? _buildBottomNav() : null,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Seção Superior com imagem de fundo
          Expanded(
            flex: showSearchResult ? 1 : 2,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Imagem de fundo
                Center(
                  child: SizedBox(
                    width: 400,
                    height: 400,
                    child: Image.asset(
                      'assets/images/encontre_estabelecimento.png',
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Seção Inferior com campos
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: showSearchResult
                  ? _buildSearchResultCard()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Campo Categoria — rótulo em cima da borda (floating label)
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              key: _categoriaFieldKey,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF9E9E9E),
                                  width: 1,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: _openCategoriasMenu,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 11),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _categoriaSelecionada == null
                                                ? (_carregandoCategorias ||
                                                        _categoriasCarregando
                                                    ? 'A carregar categorias...'
                                                    : _categoriasErro != null
                                                        ? _categoriasErro!
                                                        : 'Selecione a categoria')
                                                : (_categorias.firstWhere(
                                                        (c) =>
                                                            c['id'] ==
                                                            _categoriaSelecionada,
                                                        orElse: () => {})
                                                    ['nome'] as String? ??
                                                    ''),
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: _categoriasErro != null
                                                  ? Colors.red
                                                  : _categoriaSelecionada == null
                                                      ? const Color(0xFF757575)
                                                      : Colors.black,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFF616161),
                                          size: 24,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Positioned(
                              top: -10,
                              left: 16,
                              child: ColoredBox(
                                color: Colors.white,
                                child: Padding(
                                  padding:
                                      EdgeInsets.symmetric(horizontal: 4),
                                  child: Text(
                                    'Categoria',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_categoriasErro != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _categoriasCarregando = true;
                                  _carregandoCategorias = true;
                                  _categoriasErro = null;
                                });
                                _loadCategorias();
                              },
                              child: Text(
                                'Tentar novamente',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),

                        // Campo Morada — rótulo em cima da borda (floating label)
                        Column(
                          key: _keySecaoMorada,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFF9E9E9E),
                                      width: 1,
                                    ),
                                  ),
                                  child: TextFormField(
                                    controller: moradaController,
                                    focusNode: _moradaFocusNode,
                                    autofocus: true,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: 'Digite a morada',
                                      hintStyle: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF6A7278),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 11),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      suffixIcon: IconButton(
                                        icon: const Icon(
                                          Icons.search_rounded,
                                          color: Color(0xFFFFD600),
                                          size: 28,
                                        ),
                                        onPressed: _verificarMorada,
                                      ),
                                    ),
                                    onTap: () {
                                      // Garantir que o campo seja visível quando o teclado aparecer
                                      Future.delayed(
                                          const Duration(milliseconds: 300),
                                          () {
                                        Scrollable.ensureVisible(
                                          context,
                                          duration:
                                              const Duration(milliseconds: 300),
                                          curve: Curves.easeInOut,
                                        );
                                      });
                                    },
                                    onFieldSubmitted: (_) => _verificarMorada(),
                                  ),
                                ),
                                Positioned(
                                  top: -10,
                                  left: 16,
                                  child: ColoredBox(
                                    color: Colors.white,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Text(
                                            'Morada ',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                              color: Colors.black,
                                            ),
                                          ),
                                          Text(
                                            '*',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_carregandoSugestoes || _carregandoMorada)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _carregandoMorada
                                          ? 'A verificar morada...'
                                          : 'A buscar endereços...',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF6A7278),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_moradaNaoExiste)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Morada não encontrada. Use pelo menos 5 caracteres ou selecione uma sugestão.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red[700],
                                  ),
                                ),
                              ),
                            if (_sugestoesMorada.isNotEmpty &&
                                !_carregandoSugestoes &&
                                !_carregandoMorada &&
                                !showSearchResult)
                              Builder(
                                builder: (context) {
                                  return Container(
                                    margin: const EdgeInsets.only(top: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFF9E9E9E),
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxHeight:
                                              MediaQuery.of(context).size.height *
                                                  0.24,
                                        ),
                                        child: Scrollbar(
                                          controller: _sugestoesScrollController,
                                          thumbVisibility: true,
                                          thickness: 3,
                                          radius: const Radius.circular(6),
                                          child: ListView.separated(
                                            controller:
                                                _sugestoesScrollController,
                                            padding: EdgeInsets.zero,
                                            shrinkWrap: true,
                                            itemCount: _sugestoesMorada.length,
                                            separatorBuilder: (_, __) =>
                                                const Divider(
                                              height: 1,
                                              color: Color(0xFFE0E0E0),
                                            ),
                                            itemBuilder: (context, index) =>
                                                _buildSugestaoItem(
                                              context,
                                              _sugestoesMorada[index],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _quandoListaEstabelecimentosFicaVazia() {
    final moradaText = moradaController.text.trim();
    final catId = _categoriaSelecionada;
    if (catId != null && moradaText.isNotEmpty) {
      _navegarParaNovoEstabelecimento(
        moradaCompleta: moradaText,
        categoriaId: catId,
        coordsItem: _ultimaSugestaoComCoords,
      );
    } else {
      setState(() {
        _estabelecimentoExistente = null;
        _estabelecimentoExistenteId = null;
      });
    }
  }

  Widget _buildEstabelecimentoCard(
    Map<String, dynamic> est, {
    required bool isCarousel,
    required VoidCallback onReject,
  }) {
    final nome = est['nome']?.toString().trim().isNotEmpty == true
        ? est['nome'].toString()
        : 'Estabelecimento';
    final morada = est['morada']?.toString().trim().isNotEmpty == true
        ? est['morada'].toString()
        : 'Morada indisponível';
    final ratingValue = double.tryParse((est['rating'] ?? '').toString());
    final ratingText =
        ratingValue != null ? ratingValue.toStringAsFixed(1) : '—';
    final reviewsText = (est['reviews'] ?? '').toString();
    final fotoSize = isCarousel ? 50.0 : 62.0;

    return Container(
      width: isCarousel ? null : double.infinity,
      padding: EdgeInsets.all(isCarousel ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6A7278), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: fotoSize,
                  height: fotoSize,
                  child: _buildImagemEstabelecimento(
                    est['foto_principal']?.toString(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          fontSize: isCarousel ? 13 : 14,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: isCarousel ? 1 : 2),
                      Text(
                        morada,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                          fontSize: isCarousel ? 11 : 12,
                          color: const Color(0xFF1F252C),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                ),
              ),
            ],
          ),
          if (ratingValue != null || reviewsText.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: isCarousel ? 4 : 8),
              child: Row(
                children: [
                  if (ratingValue != null) ...[
                    Text(
                      ratingText,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: isCarousel ? 11 : 12,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStars(ratingValue),
                  ],
                  if (reviewsText.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      '$reviewsText Reviews',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        fontSize: isCarousel ? 11 : 12,
                        color: const Color(0xFF1F252C),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          SizedBox(height: isCarousel ? 8 : 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: double.infinity,
                height: isCarousel ? 40 : 48,
                child: OutlinedButton(
                    onPressed: _verificandoGerente
                        ? null
                        : () async {
                            setState(() {
                              _estabelecimentoExistente = est;
                              _estabelecimentoExistenteId =
                                  EstabelecimentosService.extrairEstabelecimentoId(est);
                            });
                            final id = _estabelecimentoExistenteId;
                            if (id == null) return;
                            debugPrint(
                                '[GerenteCheck] solicitando /estabelecimentos/$id/gerente');
                            setState(() => _verificandoGerente = true);
                            final result = await _estabelecimentosService
                                .verificarGerente(estabelecimentoId: id);
                            if (!mounted) return;
                            setState(() => _verificandoGerente = false);
                            if (result == null) return;
                            final temGerente = result['tem_gerente'] == true ||
                                (result['tem_gerente']?.toString() ?? '').toLowerCase() == 'true';
                            if (temGerente) {
                              setState(() => establishmentExists = false);
                            } else {
                              await _preferencesService.init();
                              final userIdStr =
                                  await _preferencesService.getUserIdOrFromJwt();
                              var uid = int.tryParse(userIdStr ?? '');
                              if (uid == null || uid <= 0) {
                                final res = await _onboardingService.getDados();
                                if (res.success &&
                                    res.dados?.userIndications.isNotEmpty == true) {
                                  uid = res.dados!.userIndications
                                      .map((e) => e.userId)
                                      .firstWhere(
                                        (id) => id > 0,
                                        orElse: () => 0,
                                      );
                                  if (uid > 0) {
                                    await _preferencesService.setUserId(uid.toString());
                                  }
                                }
                              }
                              if (uid != null && uid > 0) {
                                setState(() => _verificandoGerente = true);
                                final patchResult =
                                    await _estabelecimentosService.atribuirGerente(
                                  estabelecimentoId: id,
                                  usuarioId: uid,
                                );
                                if (!mounted) return;
                                setState(() => _verificandoGerente = false);
                                if (patchResult != null) {
                                  Navigator.of(context).pop();
                                  Navigator.of(context).pop();
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const GerenteAtivoDetalhePage(),
                                    ),
                                  );
                                }
                              }
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF6A7278)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    child: const Text(
                      'confirmar',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isCarousel ? 6 : 8),
                SizedBox(
                  width: double.infinity,
                  height: isCarousel ? 40 : 48,
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF6A7278)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    child: const Text(
                      'não é este',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSearchResultCard() {
    if (establishmentExists && _estabelecimentosEncontrados.isNotEmpty) {
      final isCarousel = _estabelecimentosEncontrados.length > 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'É este?',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isCarousel
                ? 'Confirme o estabelecimento que está a tentar gerenciar:'
                : 'Confirme o estabelecimento que está a tentar gerenciar:',
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 20),
          if (isCarousel)
            SizedBox(
              height: 220,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                itemCount: _estabelecimentosEncontrados.length,
                separatorBuilder: (_, __) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final est = _estabelecimentosEncontrados[index];
                  return SizedBox(
                    width: 270,
                    child: _buildEstabelecimentoCard(
                      est,
                      isCarousel: true,
                      onReject: () {
                        setState(() {
                          final novaLista = List<Map<String, dynamic>>.from(_estabelecimentosEncontrados)..removeAt(index);
                          _estabelecimentosEncontrados = novaLista;
                          if (_estabelecimentosEncontrados.isEmpty) {
                            _quandoListaEstabelecimentosFicaVazia();
                          } else {
                            _estabelecimentoExistente = _estabelecimentosEncontrados.first;
                            _estabelecimentoExistenteId = EstabelecimentosService.extrairEstabelecimentoId(_estabelecimentoExistente ?? {});
                          }
                        });
                      },
                    ),
                  );
                },
              ),
            )
          else
            _buildEstabelecimentoCard(
              _estabelecimentosEncontrados.first,
              isCarousel: false,
              onReject: () {
                setState(() {
                  _estabelecimentosEncontrados.clear();
                  _quandoListaEstabelecimentosFicaVazia();
                });
              },
            ),
          if (isCarousel) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () {
                  final moradaText = moradaController.text.trim();
                  final catId = _categoriaSelecionada;
                  if (catId == null || moradaText.isEmpty) return;
                  _navegarParaNovoEstabelecimento(
                    moradaCompleta: moradaText,
                    categoriaId: catId,
                    coordsItem: _ultimaSugestaoComCoords,
                  );
                },
                child: const Text(
                  'Não encontrou? Adicionar novo estabelecimento',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    }
    if (establishmentExists && _estabelecimentosEncontrados.isEmpty) {
      return const SizedBox.shrink();
    }
    if (!establishmentExists) {
      final est = _estabelecimentoExistente ?? {};
      final nome = est['nome']?.toString().trim().isNotEmpty == true
          ? est['nome'].toString()
          : 'Estabelecimento';
      final morada = est['morada']?.toString().trim().isNotEmpty == true
          ? est['morada'].toString()
          : 'Morada indisponível';
      // ignore: unused_local_variable
      final ratingValue =
          double.tryParse((est['rating'] ?? '').toString());
      // ignore: unused_local_variable
      final ratingText =
          ratingValue != null ? ratingValue.toStringAsFixed(1) : '—';
      // ignore: unused_local_variable
      final reviewsText = (est['reviews'] ?? '').toString();

      // Já tem gerente — mensagem, link suporte, voltar ao início
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Já Tem Gerente',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFE0E0E0)),
          const SizedBox(height: 12),
          const Text(
            'Este estabelecimento já foi reinvindicado:',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF666666),
            ),
          ),
          const SizedBox(height: 16),

          // Card do estabelecimento
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black, width: 0.5),
            ),
            child: Stack(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textMaxWidth = constraints.maxWidth * 0.60;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 62,
                            height: 62,
                            child: _buildImagemEstabelecimento(
                              est['foto_principal']?.toString(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: textMaxWidth,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nome,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                morada,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w400,
                                  fontSize: 11,
                                  color: Color(0xFF444444),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.thumb_up_outlined,
                    color: Color(0xFF444444),
                    size: 18,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE0E0E0)),
          const SizedBox(height: 12),

          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF666666),
              ),
              children: [
                TextSpan(text: 'Se acha que isto é um erro, pode '),
                TextSpan(
                  text: 'entrar em contacto com o suporte técnico.',
                  style: TextStyle(
                    color: Color.fromARGB(255, 12, 12, 12),
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE0E0E0)),
          const SizedBox(height: 24),

          // Botão voltar ao início
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFBDBDBD), width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'voltar ao início',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}
