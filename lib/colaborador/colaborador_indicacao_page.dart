import 'dart:async';

// ignore_for_file: unused_field, unused_element

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/api/categorias_service.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/onboarding_search_places_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/percurso_semanal/percurso_semanal_1_page.dart';
import 'package:carris_passageiro/percurso_semanal/percurso_semanal_3_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/vote_fav/vote_fav_welcome_page.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import 'package:carris_passageiro/api/api_config.dart';

class ColaboradorIndicacaoPage extends StatefulWidget {
  final int etapa;
  const ColaboradorIndicacaoPage({Key? key, this.etapa = 1}) : super(key: key);

  @override
  State<ColaboradorIndicacaoPage> createState() =>
      _ColaboradorIndicacaoPageState();
}

class _ColaboradorIndicacaoPageState extends State<ColaboradorIndicacaoPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _moradaController = TextEditingController();
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;
  final TextEditingController _nomeController = TextEditingController();
  int? _categoriaSelecionada;
  bool _moradaValida = false;
  bool _moradaVerificada = false;
  bool _moradaNaoExiste = false;
  bool _mostraSucesso = false;
  bool _carregandoMorada = false;
  bool _mostraNome = false;
  bool _mostraMapa = false;
  bool _finalizado = false;
  bool _showCheckIcon = false;
  Map<String, dynamic>? _estabelecimentoExistente;
  int? _confirmandoEstabelecimentoId;
  int? _confirmandoCarouselIndex;
  bool _adicionandoNovo = false;
  List<Map<String, dynamic>> _estabelecimentosEncontrados = [];
  final Set<int> _estabelecimentosFavoritados = {};
  bool _showConfetti = false;
  bool _ignorarProximaMudancaMorada = false;
  List<Map<String, dynamic>> _indicacoesFinais = [];
  int _sugestoesRequestId = 0;
  String _ultimaMoradaQuery = '';
  String _ultimoEnderecoConfirmado = '';
  List<Map<String, dynamic>> _ultimaSugestoes = [];
  String _ultimoTextoMorada = '';
  String _ultimoEnderecoPesquisado = '';

  /// Categorias vindas da API (id, nome, slug). Independente da busca de endereços.
  List<Map<String, dynamic>> _categorias = [];
  bool _carregandoCategorias = true;
  late PreferencesService _preferencesService;

  bool _categoriasCarregando = true;
  String? _categoriasErro;

  late OnboardingSearchPlacesService _searchPlacesService;
  late EstabelecimentosService _estabelecimentosService;
  Timer? _debounceTimer;
  static const _debounceDuration = Duration(milliseconds: 350);
  static const _minSearchChars = 1;
  static const _minMoradaChars = 5;
  static const _maxSugestoesVisiveis = 10;
  LatLng? _coordenadaVerificada;

  /// Sugestões de morada (autocomplete). Ao clicar numa = como escrever + clicar na lupa.
  List<Map<String, dynamic>> _sugestoesMorada = [];
  bool _carregandoSugestoes = false;
  final ScrollController _sugestoesScrollController = ScrollController();
  final FocusNode _moradaFocusNode = FocusNode();
  final GlobalKey _keySecaoMorada = GlobalKey();

  // Coordenadas de exemplo para cada etapa
  final List<LatLng> _coordenadas = [
    LatLng(38.7131, -9.1406), // Lisboa
    LatLng(38.6979, -9.4205), // Cascais
    LatLng(38.6610, -9.2044), // Oeiras
  ];

  /// Escala baseada na largura de referência (390)
  static double _rw(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.width / 390);
  }

  /// Escala baseada na altura de referência (844)
  static double _rh(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.height / 844);
  }

  /// Controle da altura do card de confirmação. Ajuste para evitar overflow.
  /// 1.0 = padrão; aumente (ex: 1.1, 1.15) para dar mais espaço ao card.
  static double _cardHeightScale(BuildContext context) {
    const scale = 1.0; // ← altere aqui (ex: 1.1 para +10% de altura)
    return scale;
  }

  @override
  void initState() {
    super.initState();
    _preferencesService = PreferencesService();
    _searchPlacesService = OnboardingSearchPlacesService(_preferencesService);
    _estabelecimentosService = EstabelecimentosService(_preferencesService);
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _shimmerAnimation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );
    _loadCategorias();
    // Regista no servidor que o utilizador entrou neste passo (ordem_fluxo) com status Incompleto
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _preferencesService.init();
      if (!mounted) return;
      await OnboardingService(_preferencesService).patchStatus(
        indicationStepEntered: widget.etapa,
      );
    });
    if (_finalizado) {
      // Mostrar confete por 2 segundos quando a página iniciar
      _showConfetti = true;
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _showConfetti = false;
          });
        }
      });
    }
    _moradaController.addListener(_onMoradaChanged);
    _moradaFocusNode.addListener(_onMoradaFocusChanged);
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

  /// Extrai a parte do endereço DEPOIS da primeira vírgula para a busca (LIKE "X%").
  /// Ex.: "Avenida da Liberdade, Lisboa, Portugal" → "Lisboa"
  /// Ex.: "Restaurante, Rua das Flores 123, Lisboa" → "Rua das Flores 123"
  String _extractMoradaQuery(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    final firstComma = trimmed.indexOf(',');
    if (firstComma < 0 || firstComma >= trimmed.length - 1) return trimmed;
    final afterComma = trimmed.substring(firstComma + 1).trim();
    if (afterComma.isEmpty) return trimmed;
    final secondComma = afterComma.indexOf(',');
    if (secondComma <= 0) return afterComma;
    return afterComma.substring(0, secondComma).trim();
  }

  String _normalizeSearchText(String input) {
    final lower = input.toLowerCase();
    final noPunct = lower.replaceAll(RegExp(r'[^\w\s]'), ' ');
    return noPunct.replaceAll(RegExp(r'\s+'), ' ').trim();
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
    final lat = double.tryParse(
        item['latitude']?.toString() ?? item['lat']?.toString() ?? '');
    final lon = double.tryParse(
        item['longitude']?.toString() ?? item['lon']?.toString() ?? '');
    final foto = (item['foto_principal'] ??
            item['foto_url'] ??
            item['foto'] ??
            item['imagem'] ??
            '')
        .toString();
    final ratingVal = item['rating'] ?? item['nota'];
    final reviewsVal = item['reviews'] ?? item['qnt_avaliacoes'];
    final rawId = item['id'] ??
        item['estabelecimento_id'] ??
        item['empresa_id'] ??
        item['estabelecimentoId'];
    final id = rawId is int
        ? rawId
        : (rawId != null ? int.tryParse(rawId.toString()) : null);
    return {
      if (id != null && id > 0) 'id': id,
      'nome': nome,
      'morada': morada,
      'display_name': displayName,
      'lat': lat,
      'lon': lon,
      'foto_principal': foto,
      'rating': ratingVal,
      'reviews': reviewsVal,
    };
  }

  void _onMoradaFocusChanged() {
    if (_moradaFocusNode.hasFocus) {
      _scrollToSecaoMorada();
      if (!_carregandoSugestoes &&
          _sugestoesMorada.isEmpty &&
          _moradaController.text.trim().length >= _minSearchChars) {
        _onMoradaChanged();
      }
    } else {
      // Só esconder sugestões depois de tempo para o tap ser processado
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted && !_moradaFocusNode.hasFocus && !_moradaVerificada) {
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
    final currentText = _moradaController.text.trim();
    if (currentText == _ultimoTextoMorada) {
      return;
    }
    _ultimoTextoMorada = currentText;
    if (_mostraSucesso && currentText == _ultimoEnderecoConfirmado) {
      return;
    }
    if (_mostraSucesso || _moradaVerificada || _mostraNome || _mostraMapa) {
      setState(() {
        _mostraSucesso = false;
        _moradaVerificada = false;
        _mostraNome = false;
        _mostraMapa = false;
        _moradaValida = false;
        _moradaNaoExiste = false;
      });
    }
    _debounceTimer?.cancel();
    if (currentText.length < _minSearchChars) {
      if (mounted) {
        setState(() {
          _carregandoSugestoes = false;
          _sugestoesMorada = [];
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _carregandoSugestoes = true;
        _sugestoesMorada = [];
      });
    }
    _debounceTimer = Timer(_debounceDuration, () async {
      final query = _moradaController.text.trim();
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
        if (_moradaController.text.trim() != query) return;
        final sugestoes =
            sugestoesOpenMaps.map(_normalizeEstabelecimento).toList();
        setState(() {
          _carregandoSugestoes = false;
          _sugestoesMorada = sugestoes;
          _ultimaSugestoes = sugestoes;
        });
        if (sugestoes.isNotEmpty) _scrollToSecaoMorada();
      } catch (e) {
        // ignore: avoid_print
        print('[Autocomplete OpenMaps] erro: $e');
        if (mounted) {
          setState(() {
            _carregandoSugestoes = false;
            _sugestoesMorada = [];
          });
        }
      }
    });
  }
  /// Ao clicar numa sugestão OpenMaps: preenche o campo e verifica no banco.
  Future<void> _quandoListaEstabelecimentosFicaVazia() async {
    setState(() {
      _estabelecimentoExistente = null;
      _mostraNome = true;
      _mostraMapa = true;
    });
    if (_coordenadaVerificada == null) {
      final moradaQuery = _extractMoradaQuery(_moradaController.text.trim());
      if (moradaQuery.length >= _minMoradaChars) {
        final sugestoes = await _searchPlacesService.buscarSugestoesOpenMaps(
          moradaQuery: moradaQuery,
          limit: 5,
        );
        if (!mounted) return;
        if (sugestoes.isNotEmpty) {
          final primeiro = _normalizeEstabelecimento(sugestoes.first);
          final lat = double.tryParse(primeiro['lat']?.toString() ?? '');
          final lon = double.tryParse(primeiro['lon']?.toString() ?? '');
          if (lat != null && lon != null) {
            setState(() => _coordenadaVerificada = LatLng(lat, lon));
          }
        }
      }
    }
  }

  void _selecionarSugestao(Map<String, dynamic> resultado) {
    final displayName = resultado['display_name'] as String? ?? '';
    final morada = resultado['morada'] as String? ?? '';
    final lat = double.tryParse(
        resultado['lat']?.toString() ?? resultado['latitude']?.toString() ?? '');
    final lon = double.tryParse(
        resultado['lon']?.toString() ?? resultado['longitude']?.toString() ?? '');
    FocusScope.of(context).unfocus();
    _debounceTimer?.cancel();
    _ignorarProximaMudancaMorada = true;
    final selected = morada.isNotEmpty ? morada : displayName;
    _moradaController.text = selected;
    _ultimoEnderecoConfirmado = selected;
    _ultimaMoradaQuery = _extractMoradaQuery(selected);
    setState(() {
      _carregandoSugestoes = false;
      _sugestoesMorada = [];
      _carregandoMorada = true;
      _moradaVerificada = false;
      _mostraSucesso = false;
      _mostraNome = false;
      _mostraMapa = false;
    });
    _shimmerController.repeat();
    _verificarMoradaNoBanco(
      endereco: selected,
      coordenadaOpenMaps:
          (lat != null && lon != null) ? LatLng(lat, lon) : null,
      jaValidadoOpenMaps: true,
    );
  }

  Widget _buildSugestaoItem(BuildContext context, Map<String, dynamic> item) {
    final displayName = item['display_name'] as String? ?? '';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selecionarSugestao(item),
        borderRadius: BorderRadius.circular(_rw(context, 12)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _rw(context, 16),
            vertical: _rh(context, 12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: _rw(context, 32),
                height: _rw(context, 32),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4C2),
                  borderRadius: BorderRadius.circular(_rw(context, 10)),
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  size: _rw(context, 18),
                  color: const Color(0xFF6A7278),
                ),
              ),
              SizedBox(width: _rw(context, 12)),
              Expanded(
                child: Text(
                  displayName,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: _rw(context, 14),
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1F252C),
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
  void dispose() {
    _debounceTimer?.cancel();
    _moradaController.removeListener(_onMoradaChanged);
    _moradaFocusNode.removeListener(_onMoradaFocusChanged);
    _moradaFocusNode.dispose();
    _sugestoesScrollController.dispose();
    _shimmerController.dispose();
    _moradaController.dispose();
    _nomeController.dispose();
    super.dispose();
  }

  Future<void> _verificarMorada() async {
    FocusScope.of(context).unfocus();
    final endereco = _moradaController.text.trim();
    final moradaQuery = _extractMoradaQuery(endereco);
    _debounceTimer?.cancel();
    _sugestoesRequestId++;
    if (endereco.isEmpty || moradaQuery.length < _minSearchChars) {
      return;
    }
    if (moradaQuery.length < _minMoradaChars) {
      setState(() {
        _carregandoMorada = false;
        _moradaVerificada = true;
        _moradaValida = false;
        _moradaNaoExiste = true;
      });
      return;
    }
    setState(() {
      _carregandoMorada = true;
      _carregandoSugestoes = false;
      _sugestoesMorada = [];
      _moradaVerificada = false;
      _moradaNaoExiste = false;
      _mostraSucesso = false;
      _mostraNome = false;
      _mostraMapa = false;
      _coordenadaVerificada = null;
    });
    _shimmerController.repeat();
    LatLng? coordenadaOpenMaps;
    final sugestoesOpenMaps =
        await _searchPlacesService.buscarSugestoesOpenMaps(
      moradaQuery: moradaQuery,
      limit: 5,
    );
    if (!mounted) return;
    if (sugestoesOpenMaps.isNotEmpty) {
      final primeiro = _normalizeEstabelecimento(sugestoesOpenMaps.first);
      final lat = double.tryParse(primeiro['lat']?.toString() ?? '');
      final lon = double.tryParse(primeiro['lon']?.toString() ?? '');
      if (lat != null && lon != null) {
        coordenadaOpenMaps = LatLng(lat, lon);
      }
    }
    await _verificarMoradaNoBanco(
      endereco: endereco,
      coordenadaOpenMaps: coordenadaOpenMaps,
    );
  }

  /// Verifica se o endereço existe no banco (categoria). Se sim: cards (só banco). Se não: novo endereço.
  /// [jaValidadoOpenMaps] true quando a seleção veio do autocomplete OpenMaps — salta a validação redundante.
  Future<void> _verificarMoradaNoBanco({
    required String endereco,
    LatLng? coordenadaOpenMaps,
    bool jaValidadoOpenMaps = false,
  }) async {
    final categoriaId = _categoriaSelecionada;
    final moradaQuery = _extractMoradaQuery(endereco);
    _ultimaMoradaQuery = moradaQuery;
    _ultimoEnderecoPesquisado = endereco;

    if (categoriaId == null) {
      if (!mounted) return;
      _shimmerController.stop();
      setState(() {
        _carregandoMorada = false;
        _moradaVerificada = false;
      });
      return;
    }

    // buscarPorMorada: sem filtro por municípios — encontra estabelecimentos indicados
    // Usa a parte após a vírgula (morada) para a busca
    final resultados = await _estabelecimentosService.buscarPorMorada(
      moradaQuery: moradaQuery,
      categoriaId: categoriaId,
      limit: 50,
    );
    final normalizados = resultados.map(_normalizeEstabelecimento).toList();

    if (!mounted) return;
    _shimmerController.stop();

    if (normalizados.isNotEmpty) {
      setState(() {
        _carregandoMorada = false;
        _moradaVerificada = true;
        _moradaValida = true;
        _moradaNaoExiste = false;
        _mostraSucesso = true;
        _mostraNome = false;
        _mostraMapa = false;
        _estabelecimentoExistente = normalizados.first;
        _estabelecimentosEncontrados = normalizados;
        _ultimoEnderecoConfirmado = endereco;
        _showCheckIcon = true;
        final first = normalizados.first;
        final lat = double.tryParse(first['lat']?.toString() ?? '');
        final lon = double.tryParse(first['lon']?.toString() ?? '');
        _coordenadaVerificada = (lat != null && lon != null)
            ? LatLng(lat, lon)
            : coordenadaOpenMaps;
      });
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showCheckIcon = false);
      });
      return;
    }

    // Se veio do autocomplete OpenMaps, não validar de novo — já é endereço válido.
    if (jaValidadoOpenMaps) {
      setState(() {
        _carregandoMorada = false;
        _moradaVerificada = true;
        _moradaValida = true;
        _moradaNaoExiste = false;
        _mostraSucesso = true;
        _mostraNome = true;
        _mostraMapa = true;
        _estabelecimentoExistente = null;
        _estabelecimentosEncontrados = [];
        _coordenadaVerificada = coordenadaOpenMaps;
      });
      return;
    }

    // Validar com OpenMaps antes de mostrar "novo endereço" (só quando NÃO veio do autocomplete).
    if (moradaQuery.length < _minMoradaChars) {
      setState(() {
        _carregandoMorada = false;
        _moradaValida = false;
        _moradaNaoExiste = true;
        _moradaVerificada = true;
      });
      return;
    }
    final sugestoesOpenMaps =
        await _searchPlacesService.buscarSugestoesOpenMaps(
      moradaQuery: moradaQuery,
      limit: 5,
    );
    if (!mounted) return;
    if (sugestoesOpenMaps.isEmpty) {
      setState(() {
        _carregandoMorada = false;
        _moradaValida = false;
        _moradaNaoExiste = true;
        _moradaVerificada = true;
      });
      return;
    }
    final primeiro = _normalizeEstabelecimento(sugestoesOpenMaps.first);
    final lat = double.tryParse(primeiro['lat']?.toString() ?? '');
    final lon = double.tryParse(primeiro['lon']?.toString() ?? '');
    final coordValidada = (lat != null && lon != null)
        ? LatLng(lat, lon)
        : coordenadaOpenMaps;

    setState(() {
      _carregandoMorada = false;
      _moradaVerificada = true;
      _moradaValida = true;
      _moradaNaoExiste = false;
      _mostraSucesso = true;
      _mostraNome = true;
      _mostraMapa = true;
      _estabelecimentoExistente = null;
      _estabelecimentosEncontrados = [];
      _coordenadaVerificada = coordValidada;
    });
  }

  Widget _buildSkeletonResultados(BuildContext context) {
    const base = Color(0xFFE0E0E0);
    const highlight = Color(0xFFF5F5F5);
    return Padding(
      padding: EdgeInsets.only(top: _rh(context, 16)),
      child: AnimatedBuilder(
        animation: _shimmerAnimation,
        builder: (context, _) {
          final t = (_shimmerAnimation.value + 2) / 4; // 0..1
          final color = Color.lerp(base, highlight, t)!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: _rh(context, 14),
                width: _rw(context, 220),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(_rw(context, 4)),
                ),
              ),
              SizedBox(height: _rh(context, 8)),
              Container(
                height: _rh(context, 14),
                width: _rw(context, 280),
                decoration: BoxDecoration(
                  color: Color.lerp(highlight, base, t)!,
                  borderRadius: BorderRadius.circular(_rw(context, 4)),
                ),
              ),
              SizedBox(height: _rh(context, 20)),
              Container(
                height: _rh(context, 48),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(_rw(context, 12)),
                ),
              ),
              SizedBox(height: _rh(context, 16)),
              Container(
                height: _rh(context, 180),
                decoration: BoxDecoration(
                  color: Color.lerp(highlight, base, t)!,
                  borderRadius: BorderRadius.circular(_rw(context, 12)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _continuar() async {
    if (!_moradaValida) return;
    final prefs = PreferencesService();
    await prefs.init();

    // Se for novo estabelecimento (indicou novidade), chamar API adicionar primeiro
    final ehNovoEstabelecimento = _estabelecimentosEncontrados.isEmpty &&
        _mostraNome &&
        _nomeController.text.trim().isNotEmpty &&
        _moradaController.text.trim().isNotEmpty;

    Map<String, dynamic>? resultadoAdicionar;
    if (ehNovoEstabelecimento) {
      if (_adicionandoNovo) return;
      setState(() => _adicionandoNovo = true);
      final resultado = await _estabelecimentosService.adicionar(
        nome: _nomeController.text.trim(),
        morada: _moradaController.text.trim(),
        categoriaId: _categoriaSelecionada,
        indicacao: true,
      );
      if (!mounted) return;
      setState(() => _adicionandoNovo = false);
      if (resultado == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não foi possível adicionar o estabelecimento. Tente novamente.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: const Color(0xFFF31260),
              ),
            ),
            backgroundColor: const Color(0xFFFEE7EF),
          ),
        );
        return;
      }
      resultadoAdicionar = resultado;
      await XpService(prefs).adicionar(
        pontos: 50,
        referenciaTipoId: XpReferenciaTipo.userIndication,
        referenciaEntidadeId: widget.etapa,
      );
      if (!mounted) return;
    }

    int? id;
    if (resultadoAdicionar != null) {
      id = EstabelecimentosService.extrairEstabelecimentoId(resultadoAdicionar);
      if (kDebugMode) debugPrint('[Indicacao] ID do novo (adicionar): $id');
    } else if (_estabelecimentoExistente != null) {
      id = EstabelecimentosService.extrairEstabelecimentoId(_estabelecimentoExistente!);
      if (kDebugMode) debugPrint('[Indicacao] ID do existente: $id | keys: ${_estabelecimentoExistente!.keys.toList()}');
    } else if (kDebugMode) {
      debugPrint('[Indicacao] Nenhuma fonte de ID (novo falhou ou existente vazio)');
    }

    await prefs.setIndicacaoEstabelecimento(
      widget.etapa,
      _nomeController.text.trim(),
      _moradaController.text.trim(),
      id: id,
    );
    // Regista na tabela user_indications o local_id escolhido e marca o passo como Completo
    if (id != null) {
      await OnboardingService(prefs).confirmIndication(
        localId: id,
        ordem: widget.etapa,
      );
    }
    await OnboardingService(prefs)
        .patchStatus(indicationCompleted: widget.etapa);
    if (!mounted) return;
    if (widget.etapa < 3) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
              ColaboradorIndicacaoPage(etapa: widget.etapa + 1),
        ),
      );
    } else {
      final lista = await prefs.getIndicacoesEstabelecimentos();
      if (!mounted) return;
      if (kDebugMode && lista != null) {
        for (var i = 0; i < lista.length; i++) {
          final e = lista[i];
          debugPrint('[Indicacao] Final[$i] nome=${e['nome']} id=${e['id']} keys=${e.keys.toList()}');
        }
      }
      setState(() {
        _finalizado = true;
        _indicacoesFinais = lista ?? [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finalizado) {
      final size = MediaQuery.of(context).size;
      return Scaffold(
        backgroundColor: const Color(0xFF397dbc),
        body: Stack(
          children: [
            // Fundo full-screen — NÃO é empurrado pelo card
            Positioned.fill(
              child: Stack(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: size.height * 0.45,
                    child: Stack(
                      children: [
                        Positioned(
                          top: -size.height * 0.1,
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Image.asset(
                            'assets/images/foto_colaborador.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xFF397dbc),
                              ],
                              stops: [0.3, 0.9],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Card empurra o conteúdo (não o fundo)
            NotificationCardOverlay(
              dismissTag: 'colaborador_indicacao_finalizado',
              text: 'Novo recurso desbloqueado!',
              isGreen: false,
              margin: EdgeInsets.only(
                top: _rh(context, 40),
                left: _rw(context, 24),
                right: _rw(context, 24),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    SizedBox(height: size.height * 0.18),
                    // Conteúdo principal
                    Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Inter',
                                fontSize: _rw(context, 32),
                              ),
                              children: const [
                                TextSpan(
                                  text: 'que ',
                                  style: TextStyle(fontWeight: FontWeight.w400),
                                ),
                                TextSpan(
                                  text: 'gosto\n',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                                TextSpan(
                                  text: 'excelente!',
                                  style: TextStyle(fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: _rh(context, 8)),
                          Text(
                            'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu.',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: _rw(context, 15),
                            ),
                          ),
                          SizedBox(height: _rh(context, 20)),
                          Column(
                            children: _indicacoesFinais.isEmpty
                                ? [
                                    _buildEstabelecimentoCard(
                                        context,
                                        {'nome': 'Pizzaria Lisboa', 'morada': 'Bairro Do Avillez - Rua Nova Da Trindade, 18, 1200-303 Lisboa'}),
                                    _buildEstabelecimentoCard(
                                        context,
                                        {'nome': 'Izakaya Cascais', 'morada': 'Rua Do Poço Novo 180, 2750-079 Cascais, Portugal'}),
                                    _buildEstabelecimentoCard(
                                        context,
                                        {'nome': 'Duello', 'morada': 'Rua Do Bonjardim Secreto 233, 4400-114. Porto, Portugal'}),
                                  ]
                                : _indicacoesFinais
                                    .map((e) => _buildEstabelecimentoCard(context, e))
                                    .toList(),
                          ),
                          SizedBox(height: _rh(context, 10)),
                          Center(
                            child: SizedBox(
                              width: _rw(context, 265),
                              height: _rh(context, 52),
                              child: ElevatedButton(
                                onPressed: () async {
                                  TapFeedback.tap();
                                  final contagem = await XpService(_preferencesService)
                                      .getContagemPorReferencia('onboarding');
                                  if (!context.mounted) return;
                                  final count = contagem ?? 0;
                                  Widget destination;
                                  if (count >= 3) {
                                    destination = MainNavigation(preferencesService: _preferencesService);
                                  } else if (count == 2) {
                                    destination = VoteFavWelcomePage(preferencesService: _preferencesService);
                                  } else if (count == 1) {
                                    destination = PercursoSemanal3Page(preferencesService: _preferencesService);
                                  } else {
                                    destination = PercursoSemanal1Page(preferencesService: _preferencesService);
                                  }
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => destination,
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD600),
                                  foregroundColor: Colors.black,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(_rw(context, 10)),
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'concluir',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                        fontSize: _rw(context, 13),
                                      ),
                                    ),
                                    SizedBox(width: _rw(context, 8)),
                                    Icon(Icons.chevron_right,
                                        size: _rw(context, 22)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 32)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_showConfetti)
              Positioned.fill(
                child: Image.asset(
                  'assets/images/animacao.gif',
                  fit: BoxFit.cover,
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: -MediaQuery.of(context).size.height * 0.50,
            left: 0,
            right: 0,
            child: Image.asset(
              'assets/images/foto_colaborador.png',
              fit: BoxFit.cover,
              height: MediaQuery.of(context).size.height * 1,
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding:
                    EdgeInsets.only(
                        top: MediaQuery.of(context).size.height * 0.22,
                        left: 0,
                        right: 0,
                        bottom: _rh(context, 24)),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(_rw(context, 24)),
                      topRight: Radius.circular(_rw(context, 24)),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: _rw(context, 24),
                        vertical: _rh(context, 32)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${widget.etapa}',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w900,
                                    fontSize: _rw(context, 35),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.only(
                                      left: _rw(context, 2),
                                      bottom: _rh(context, 1)),
                                  child: Text(
                                    '/3',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                      fontSize: _rw(context, 23),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(width: _rw(context, 25)),
                            Expanded(
                              child: Text(
                                widget.etapa == 1
                                    ? 'primeiro indicado'
                                    : widget.etapa == 2
                                        ? 'segundo indicado'
                                        : 'terceiro indicado',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                  fontSize: _rw(context, 23),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: _rh(context, 32)),
                        // Campo Categoria — rótulo em cima da borda (floating label)
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(_rw(context, 12)),
                                border: Border.all(
                                  color: const Color(0xFF9E9E9E),
                                  width: 1,
                                ),
                              ),
                              child: DropdownButtonFormField<int>(
                                value: _categoriaSelecionada,
                                isExpanded: true,
                                hint: Text(
                                  _carregandoCategorias || _categoriasCarregando
                                      ? 'A carregar categorias...'
                                      : _categoriasErro != null
                                          ? _categoriasErro!
                                          : 'Selecione a categoria',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: _rw(context, 13),
                                    color: _categoriasErro != null
                                        ? Colors.red
                                        : const Color(0xFF757575),
                                  ),
                                ),
                                selectedItemBuilder: (BuildContext ctx) {
                                  return _categorias.map<Widget>((c) {
                                    final nome = c['nome'] as String? ?? '';
                                    return Text(
                                      nome,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: _rw(context, 13),
                                        color: Colors.black,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    );
                                  }).toList();
                                },
                                dropdownColor: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(_rw(context, 12)),
                                menuMaxHeight: _rh(context, 320),
                                items: _categorias
                                    .map((c) {
                                      final id = c['id'] as int?;
                                      final nome = c['nome'] as String? ?? '';
                                      if (id == null) return null;
                                      return DropdownMenuItem<int>(
                                        value: id,
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                              vertical: _rh(context, 12)),
                                          child: Text(
                                            nome,
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: _rw(context, 13),
                                              color: Colors.black,
                                            ),
                                          ),
                                        ),
                                      );
                                    })
                                    .whereType<DropdownMenuItem<int>>()
                                    .toList(),
                                onChanged: (_carregandoCategorias ||
                                        _categoriasCarregando ||
                                        _categoriasErro != null)
                                    ? null
                                    : (value) {
                                        setState(() {
                                          _categoriaSelecionada = value;
                                        });
                                      },
                                icon: Padding(
                                  padding:
                                      EdgeInsets.only(right: _rw(context, 12)),
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: const Color(0xFF616161),
                                    size: _rw(context, 24),
                                  ),
                                ),
                                decoration: InputDecoration(
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: _rw(context, 16),
                                      vertical: _rh(context, 11)),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                ),
                              ),
                            ),
                            Positioned(
                              top: _rh(context, -10),
                              left: _rw(context, 16),
                              child: Container(
                                color: Colors.white,
                                padding: EdgeInsets.symmetric(
                                    horizontal: _rw(context, 4)),
                                child: Text(
                                  'Categoria',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: _rw(context, 12),
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_categoriasErro != null)
                          Padding(
                            padding: EdgeInsets.only(top: _rh(context, 8)),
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
                                  fontFamily: 'Inter',
                                  fontSize: _rw(context, 13),
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                          ),
                        SizedBox(height: _rh(context, 24)),
                        // Campo Morada * — rótulo em cima da borda (floating label)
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
                                    borderRadius:
                                        BorderRadius.circular(_rw(context, 12)),
                                    border: Border.all(
                                      color: _moradaNaoExiste
                                          ? const Color(0xFFF31260)
                                          : const Color(0xFF9E9E9E),
                                      width: 1,
                                    ),
                                  ),
                                  child: TextFormField(
                                    controller: _moradaController,
                                    focusNode: _moradaFocusNode,
                                    style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: _rw(context, 13),
                                        color: Colors.black),
                                    decoration: InputDecoration(
                                      hintText: widget.etapa == 1
                                          ? 'Rua Nova da Trindade, 18, Lisboa'
                                          : widget.etapa == 2
                                              ? 'Rua do Poço Novo 180, Cascais'
                                              : 'Av. Marginal, Oeiras',
                                      hintStyle: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: _rw(context, 13),
                                          color: const Color(0xFF6A7278)),
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: _rw(context, 16),
                                          vertical: _rh(context, 11)),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          (_showCheckIcon ||
                                                  (_moradaVerificada &&
                                                      !_carregandoMorada &&
                                                      !_carregandoSugestoes &&
                                                      !_moradaFocusNode.hasFocus))
                                              ? Icons.check_circle
                                              : Icons.search_rounded,
                                          color: const Color(0xFFFFD600),
                                          size: _rw(context, 28),
                                        ),
                                        onPressed: _verificarMorada,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: _rh(context, -10),
                                  left: _rw(context, 16),
                                  child: Container(
                                    color: Colors.white,
                                    padding: EdgeInsets.symmetric(
                                        horizontal: _rw(context, 4)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Morada ',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontWeight: FontWeight.w600,
                                            fontSize: _rw(context, 12),
                                            color: Colors.black,
                                          ),
                                        ),
                                        Text(
                                          '*',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontWeight: FontWeight.w500,
                                            fontSize: _rw(context, 14),
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_carregandoSugestoes)
                              Padding(
                                padding: EdgeInsets.only(top: _rh(context, 8)),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: _rw(context, 16),
                                      height: _rh(context, 16),
                                      child: const CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                    SizedBox(width: _rw(context, 8)),
                                    Text(
                                      'A buscar endereços...',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: _rw(context, 13),
                                        color: const Color(0xFF6A7278),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_sugestoesMorada.isNotEmpty &&
                                !_carregandoSugestoes &&
                                !_moradaVerificada &&
                                !_mostraSucesso)
                              Builder(
                                builder: (context) {
                                  final hasMaisSugestoes =
                                      _sugestoesMorada.length >
                                          _maxSugestoesVisiveis;
                                  final sugestoesVisiveis = hasMaisSugestoes
                                      ? _sugestoesMorada
                                          .take(_maxSugestoesVisiveis)
                                          .toList()
                                      : _sugestoesMorada;
                                  return Container(
                                    margin: EdgeInsets.only(top: _rh(context, 8)),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.circular(_rw(context, 12)),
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
                                      borderRadius: BorderRadius.circular(
                                          _rw(context, 12)),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxHeight: MediaQuery.of(context)
                                                  .size
                                                  .height *
                                              0.24,
                                        ),
                                        child: Stack(
                                          children: [
                                            Scrollbar(
                                              controller:
                                                  _sugestoesScrollController,
                                              thumbVisibility: true,
                                              thickness: _rw(context, 3),
                                              radius:
                                                  Radius.circular(_rw(context, 6)),
                                              child: ListView.separated(
                                                controller:
                                                    _sugestoesScrollController,
                                                padding: EdgeInsets.zero,
                                                shrinkWrap: true,
                                                itemCount:
                                                    sugestoesVisiveis.length,
                                                separatorBuilder: (_, __) =>
                                                    Divider(
                                                  height: 1,
                                                  color:
                                                      const Color(0xFFE0E0E0),
                                                ),
                                                itemBuilder: (context, index) =>
                                                    _buildSugestaoItem(
                                                  context,
                                                  sugestoesVisiveis[index],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                        if (_moradaVerificada &&
                            _estabelecimentosEncontrados.isNotEmpty &&
                            !_carregandoMorada)
                          Builder(
                            builder: (context) {
                              final isCarousel =
                                  _estabelecimentosEncontrados.length > 1;
                              if (!isCarousel) {
                                return Padding(
                                  padding: EdgeInsets.only(top: _rh(context, 12)),
                                  child: _buildEstabelecimentoExistenteCard(
                                    context,
                                    _estabelecimentosEncontrados.first,
                                    isCarousel: false,
                                    onReject: () {
                                      setState(() =>
                                          _estabelecimentosEncontrados.clear());
                                      _quandoListaEstabelecimentosFicaVazia();
                                    },
                                  ),
                                );
                              }
                              return Padding(
                                padding: EdgeInsets.only(top: _rh(context, 12)),
                                child: SizedBox(
                                  height: MediaQuery.of(context).size.height *
                                      0.27 *
                                      _cardHeightScale(context),
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: _rw(context, 12),
                                      vertical: _rh(context, 8),
                                    ),
                                    itemCount: _estabelecimentosEncontrados.length,
                                    separatorBuilder: (_, __) =>
                                        SizedBox(width: _rw(context, 16)),
                                    itemBuilder: (context, index) => SizedBox(
                                      width: _rw(context, 270),
                                      child: _buildEstabelecimentoExistenteCard(
                                        context,
                                        _estabelecimentosEncontrados[index],
                                        isCarousel: true,
                                        carouselIndex: index,
                                        onReject: () {
                                          setState(() =>
                                              _estabelecimentosEncontrados
                                                  .removeAt(index));
                                          if (_estabelecimentosEncontrados
                                              .isEmpty) {
                                            _quandoListaEstabelecimentosFicaVazia();
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          ],
                        ),
                        if (_carregandoMorada)
                          _buildSkeletonResultados(context),
                        if (_moradaVerificada &&
                            !_carregandoMorada &&
                            _moradaNaoExiste)
                          Padding(
                            padding: EdgeInsets.only(top: _rh(context, 8)),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE7EF),
                                borderRadius:
                                    BorderRadius.circular(_rw(context, 12)),
                              ),
                              child: Row(
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(left: _rw(context, 12)),
                                    child: SvgPicture.asset(
                                      'assets/icons/warning-2.svg',
                                      width: _rw(context, 24),
                                      height: _rw(context, 24),
                                    ),
                                  ),
                                  SizedBox(width: _rw(context, 12)),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'Este endereço não existe.',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: _rw(context, 13),
                                          color: const Color(0xFFF31260),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () {
                                      TapFeedback.tap();
                                      setState(() {
                                        _moradaNaoExiste = false;
                                        _moradaController.clear();
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(
                                        _rw(context, 12)),
                                    child: Padding(
                                      padding: EdgeInsets.all(_rw(context, 12)),
                                      child: SvgPicture.asset(
                                        'assets/icons/icone_x_red.svg',
                                        width: _rw(context, 24),
                                        height: _rw(context, 24),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (!_carregandoMorada &&
                            (_mostraSucesso || _mostraNome))
                          Padding(
                            padding: EdgeInsets.only(top: _rh(context, 16)),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_estabelecimentosEncontrados.isEmpty) ...[
                                  Text(
                                    'Incrível! Trouxe uma novidade!\nComplete os dados do estabelecimento:',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                      fontSize: _rw(context, 14),
                                    ),
                                  ),
                                  SizedBox(height: _rh(context, 16)),
                                  // Campo Nome * — mesmo estilo: rótulo em cima da borda
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                              _rw(context, 12)),
                                          border: Border.all(
                                            color: const Color(0xFF9E9E9E),
                                            width: 1,
                                          ),
                                        ),
                                        child: TextFormField(
                                          controller: _nomeController,
                                          style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: _rw(context, 13),
                                              color: Colors.black),
                                          decoration: InputDecoration(
                                            hintText: 'Nome do estabelecimento',
                                            hintStyle: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: _rw(context, 13),
                                                color: const Color(0xFF757575)),
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                    horizontal:
                                                        _rw(context, 16),
                                                    vertical: _rh(context, 11)),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                          ),
                                          onChanged: (_) => setState(() {}),
                                        ),
                                      ),
                                      Positioned(
                                        top: _rh(context, -10),
                                        left: _rw(context, 16),
                                        child: Container(
                                          color: Colors.white,
                                          padding: EdgeInsets.symmetric(
                                              horizontal: _rw(context, 4)),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Nome ',
                                                style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: _rw(context, 14),
                                                  color: Colors.black,
                                                ),
                                              ),
                                              Text(
                                                '*',
                                                style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: _rw(context, 14),
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: _rh(context, 16)),
                                  if (_mostraMapa)
                                    SizedBox(
                                      height: MediaQuery.of(context)
                                              .size
                                              .height *
                                          0.20,
                                      child: FlutterMap(
                                        options: MapOptions(
                                          center: _coordenadaVerificada ??
                                              _coordenadas[widget.etapa - 1],
                                          zoom: 15,
                                        ),
                                        children: [
                                          TileLayer(
                                            urlTemplate:
                                                ApiConfig.tileUrl,
                                            userAgentPackageName:
                                                'com.example.carris_passageiro',
                                          ),
                                          MarkerLayer(
                                            markers: [
                                              Marker(
                                                width: _rw(context, 40),
                                                height: _rw(context, 40),
                                                point: _coordenadaVerificada ??
                                                    _coordenadas[
                                                        widget.etapa - 1],
                                                child: Icon(Icons.location_on,
                                                    color: Colors.red,
                                                    size: _rw(context, 40)),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  SizedBox(height: _rh(context, 24)),
                                  Center(
                                    child: SizedBox(
                                      width: _rw(context, 242),
                                      height: _rh(context, 48),
                                      child: ElevatedButton(
                                        onPressed: _nomeController.text
                                                    .isNotEmpty &&
                                                !_adicionandoNovo
                                            ? () {
                                                TapFeedback.tap();
                                                _continuar();
                                              }
                                            : null,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              _nomeController.text.isNotEmpty &&
                                                      !_adicionandoNovo
                                                  ? const Color(0xFFFFD600)
                                                  : const Color(0xFFE0E0E0),
                                          foregroundColor: Colors.black,
                                          elevation: 0,
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                                _rw(context, 10)),
                                          ),
                                        ),
                                        child: _adicionandoNovo
                                            ? SizedBox(
                                                width: _rw(context, 24),
                                                height: _rw(context, 24),
                                                child: const CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.black,
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'continua',
                                                    style: TextStyle(
                                                      fontFamily: 'Inter',
                                                      fontWeight: FontWeight.w500,
                                                      fontSize: _rw(context, 13),
                                                    ),
                                                  ),
                                                  SizedBox(width: _rw(context, 8)),
                                                  Icon(
                                                    Icons.chevron_right,
                                                    size: _rw(context, 22),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        if (!_mostraSucesso)
                          Padding(
                            padding: EdgeInsets.only(top: _rh(context, 24)),
                            child: Center(
                              child: SizedBox(
                                width: _rw(context, 242),
                                height: _rh(context, 48),
                                child: ElevatedButton(
                                  onPressed: _moradaValida ? _continuar : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE0E0E0),
                                    foregroundColor: Colors.black,
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          _rw(context, 14)),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'continua',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontWeight: FontWeight.w500,
                                          fontSize: _rw(context, 13),
                                        ),
                                      ),
                                      SizedBox(width: _rw(context, 8)),
                                      Icon(
                                        Icons.chevron_right,
                                        size: _rw(context, 22),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFavorito(Map<String, dynamic> est) async {
    final id = EstabelecimentosService.extrairEstabelecimentoId(est);
    if (id == null) {
      if (kDebugMode) {
        debugPrint('[Indicacao] _toggleFavorito: sem id | keys: ${est.keys.toList()}');
      }
      return;
    }
    final isFavoritado = _estabelecimentosFavoritados.contains(id);
    final acao = isFavoritado ? 'remover' : 'favoritar';
    final res = await _estabelecimentosService.favoritar(
      estabelecimentoId: id,
      acao: acao,
    );
    if (!mounted) return;
    if (kDebugMode) {
      debugPrint('[Indicacao] Favoritar id=$id acao=$acao: ${res != null ? "OK" : "FALHOU"}');
    }
    setState(() {
      if (res != null) {
        if (isFavoritado) {
          _estabelecimentosFavoritados.remove(id);
        } else {
          _estabelecimentosFavoritados.add(id);
        }
      }
    });
  }

  Widget _buildEstabelecimentoCard(
      BuildContext context, Map<String, dynamic> est) {
    final nome = est['nome']?.toString() ?? '';
    final endereco = est['morada']?.toString() ?? '';
    final id = EstabelecimentosService.extrairEstabelecimentoId(est);
    final isFavoritado = id != null && _estabelecimentosFavoritados.contains(id);
    final podeFavoritar = id != null;
    if (kDebugMode && !podeFavoritar) {
      debugPrint('[Indicacao] Estabelecimento sem id: "$nome" | keys: ${est.keys.toList()}');
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(_rw(context, 14)),
      margin: EdgeInsets.only(bottom: _rh(context, 10)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_rw(context, 8)),
        border: Border.all(
          color: Colors.black,
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                    fontSize: _rw(context, 16),
                    color: Colors.black,
                  ),
                ),
                Text(
                  endereco,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    fontSize: _rw(context, 11),
                    color: const Color(0xFF444444),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: _rw(context, 8)),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: podeFavoritar
                ? () {
                    TapFeedback.tap();
                    _toggleFavorito(est);
                  }
                : null,
            icon: Icon(
              isFavoritado ? Icons.thumb_up : Icons.thumb_up_outlined,
              color: isFavoritado
                  ? const Color(0xFFFFD600)
                  : (podeFavoritar ? const Color(0xFF444444) : Colors.grey),
              size: _rw(context, 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstabelecimentoExistenteCard(
    BuildContext context,
    Map<String, dynamic> estabelecimento, {
    double? cardWidth,
    bool isCarousel = false,
    int? carouselIndex,
    VoidCallback? onReject,
  }) {
    final nome = estabelecimento['nome']?.toString() ?? '';
    final morada = estabelecimento['morada']?.toString() ?? '';
    final foto = estabelecimento['foto_principal']?.toString() ?? '';
    final ratingRaw = estabelecimento['rating'];
    final reviewsRaw = estabelecimento['reviews'];
    final rating = ratingRaw is num ? ratingRaw.toDouble() : null;
    final reviews = reviewsRaw is num ? reviewsRaw.toInt() : null;
    final rawId = estabelecimento['id'];
    final localId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '');
    final estaConfirmando = isCarousel && carouselIndex != null
        ? _confirmandoCarouselIndex == carouselIndex
        : (localId != null && _confirmandoEstabelecimentoId == localId);
    final pad = isCarousel ? _rw(context, 12) : _rw(context, 14);
    final fontSizeNome = isCarousel ? _rw(context, 13) : _rw(context, 14);
    final fontSizeMorada = isCarousel ? _rw(context, 11) : _rw(context, 12);
    final fotoSize = isCarousel ? _rw(context, 50) : _rw(context, 62);
    final btnHeight = isCarousel ? _rh(context, 40) : _rh(context, 48);

    return Container(
      width: cardWidth ?? double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_rw(context, 12)),
        border: Border.all(color: const Color(0xFF6A7278), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(_rw(context, 8)),
                  child: SizedBox(
                    width: fotoSize,
                    height: double.infinity,
                    child: foto.isNotEmpty
                        ? Image.network(
                            foto,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildFotoFallback(),
                          )
                        : _buildFotoFallback(),
                  ),
                ),
                SizedBox(width: _rw(context, 12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          fontSize: fontSizeNome,
                          color: Colors.black,
                        ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: isCarousel ? _rh(context, 1) : _rh(context, 2)),
                      Text(
                        morada,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                          fontSize: fontSizeMorada,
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
          ),
          if (rating != null || reviews != null)
            Padding(
              padding: EdgeInsets.only(top: isCarousel ? _rh(context, 4) : _rh(context, 8)),
              child: Row(
                children: [
                  if (rating != null) ...[
                    Text(
                      rating.toStringAsFixed(1),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: fontSizeMorada,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(width: _rw(context, 8)),
                    _buildStars(context, rating),
                  ],
                  if (reviews != null) ...[
                    SizedBox(width: _rw(context, 6)),
                    Text(
                      '${NumberFormat('#,##0', 'en_US').format(reviews)} Reviews',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        fontSize: fontSizeMorada,
                        color: const Color(0xFF1F252C),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          SizedBox(height: isCarousel ? _rh(context, 8) : _rh(context, 12)),
          SizedBox(
            width: double.infinity,
            height: btnHeight,
            child: OutlinedButton(
              onPressed: (_confirmandoCarouselIndex != null ||
                          _confirmandoEstabelecimentoId != null)
                  ? null
                  : () async {
                      TapFeedback.tap();
                      if (localId == null) return;
                      setState(() {
                        if (isCarousel && carouselIndex != null) {
                          _confirmandoCarouselIndex = carouselIndex;
                          _confirmandoEstabelecimentoId = null;
                        } else {
                          _confirmandoEstabelecimentoId = localId;
                          _confirmandoCarouselIndex = null;
                        }
                      });
                      final prefs = PreferencesService();
                      await prefs.init();
                      final ok = await OnboardingService(prefs).confirmIndication(
                        localId: localId,
                        ordem: widget.etapa,
                      );
                      if (ok) {
                        await XpService(prefs).adicionar(
                          pontos: 50,
                          referenciaTipoId: XpReferenciaTipo.userIndication,
                          referenciaEntidadeId: widget.etapa,
                        );
                      }
                      if (!mounted) return;
                      setState(() {
                        _confirmandoEstabelecimentoId = null;
                        _confirmandoCarouselIndex = null;
                      });
                      _estabelecimentoExistente = estabelecimento;
                      _nomeController.text = nome;
                      _ignorarProximaMudancaMorada = true;
                      _moradaController.text =
                          (estabelecimento['morada'] ?? '').toString();
                      setState(() {
                        _sugestoesMorada = [];
                        _carregandoSugestoes = false;
                      });
                      _continuar();
                    },
              style: OutlinedButton.styleFrom(
                side: estaConfirmando
                    ? BorderSide.none
                    : const BorderSide(color: Color(0xFF6A7278)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_rw(context, 8)),
                ),
                backgroundColor: estaConfirmando
                    ? const Color(0xFFFFD600)
                    : Colors.white,
              ),
              child: Text(
                'confirmar',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                  fontSize: _rw(context, 12),
                  color: Colors.black,
                ),
              ),
            ),
          ),
          SizedBox(height: isCarousel ? _rh(context, 6) : _rh(context, 8)),
          SizedBox(
            width: double.infinity,
            height: btnHeight,
            child: OutlinedButton(
              onPressed: () {
                TapFeedback.tap();
                if (onReject != null) {
                  onReject();
                  return;
                }
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      _estabelecimentoExistente = null;
                      _confirmandoEstabelecimentoId = null;
                      _confirmandoCarouselIndex = null;
                    });
                  }
                });
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF6A7278)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_rw(context, 8)),
                ),
                backgroundColor: Colors.white,
              ),
              child: Text(
                'não é este',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                  fontSize: _rw(context, 12),
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFotoFallback() {
    return Container(
      color: const Color(0xFFEDEDED),
      child: const Icon(
        Icons.storefront,
        color: Color(0xFF9E9E9E),
      ),
    );
  }

  Widget _buildStars(BuildContext context, double rating) {
    final fullStars = rating.floor().clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < fullStars) {
          return Icon(Icons.star,
              size: _rw(context, 18), color: const Color(0xFFFFD600));
        }
        return Icon(Icons.star_border,
            size: _rw(context, 18), color: const Color(0xFF1F252C));
      }),
    );
  }
}
