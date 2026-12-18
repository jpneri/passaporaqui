import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/api/categorias_service.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/onboarding_search_places_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/api/api_config.dart';

/// Conteúdo do formulário de indicação (categoria, morada, cards, "novidade").
/// Usado em ColaboradorIndicacaoPage e no modal Registar Estabelecimento.
class IndicacaoFormContent extends StatefulWidget {
  const IndicacaoFormContent({
    Key? key,
    this.etapa = 1,
    this.hintMorada = 'Rua Nova da Trindade, 18, Lisboa',
    required this.onSuccess,
    this.scrollController,
    this.preferencesService,
    this.onSugestoesChanged,
    this.onCardsConfirmacaoChanged,
    this.onNovidadeChanged,
    this.onMoradaFocusChanged,
  }) : super(key: key);

  final int etapa;
  final String hintMorada;
  final void Function(Map<String, dynamic> estabelecimento) onSuccess;
  final ScrollController? scrollController;
  /// Usar o PreferencesService da app (já inicializado) para evitar "token inválido".
  final PreferencesService? preferencesService;
  /// Chamado quando as sugestões de morada aparecem (true) ou desaparecem (false).
  final void Function(bool hasSugestoes)? onSugestoesChanged;
  /// Chamado quando os cards de confirmação aparecem (true) ou desaparecem (false).
  final void Function(bool hasCards)? onCardsConfirmacaoChanged;
  /// Chamado quando a secção "Trouxe uma novidade" aparece (true) ou desaparece (false).
  final void Function(bool hasNovidade)? onNovidadeChanged;
  /// Chamado quando o campo morada ganha (true) ou perde (false) o foco.
  final void Function(bool hasFocus)? onMoradaFocusChanged;

  @override
  State<IndicacaoFormContent> createState() => _IndicacaoFormContentState();
}

class _IndicacaoFormContentState extends State<IndicacaoFormContent>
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
  bool _showCheckIcon = false;
  Map<String, dynamic>? _estabelecimentoExistente;
  int? _confirmandoEstabelecimentoId;
  int? _confirmandoCarouselIndex;
  bool _adicionandoNovo = false;
  List<Map<String, dynamic>> _estabelecimentosEncontrados = [];
  bool _ignorarProximaMudancaMorada = false;
  int _sugestoesRequestId = 0;
  String _ultimoEnderecoConfirmado = '';
  List<Map<String, dynamic>> _ultimaSugestoes = [];
  String _ultimoTextoMorada = '';
  String _ultimoEnderecoPesquisado = '';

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

  List<Map<String, dynamic>> _sugestoesMorada = [];
  bool _carregandoSugestoes = false;
  final ScrollController _sugestoesScrollController = ScrollController();
  final FocusNode _moradaFocusNode = FocusNode();
  final GlobalKey _keySecaoMorada = GlobalKey();
  final GlobalKey _keySecaoCardsConfirmacao = GlobalKey();
  final GlobalKey _keySecaoNovidade = GlobalKey();

  final List<LatLng> _coordenadas = [
    LatLng(38.7131, -9.1406),
    LatLng(38.6979, -9.4205),
    LatLng(38.6610, -9.2044),
  ];

  static double _rw(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.width / 390);
  static double _rh(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.height / 844);
  static double _cardHeightScale(BuildContext context) => 1.0;

  @override
  void initState() {
    super.initState();
    _preferencesService = widget.preferencesService ?? PreferencesService();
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
    _moradaController.addListener(_onMoradaChanged);
    _moradaFocusNode.addListener(_onMoradaFocusChanged);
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

  /// Extrai morada para busca: inclui rua e número (até à 2.ª vírgula, se existir), para endereços tipo "Rua X, 18, 1000-000 Lisboa".
  String _extractMoradaQuery(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    final firstComma = trimmed.indexOf(',');
    if (firstComma <= 0) return trimmed;
    final secondComma = trimmed.indexOf(',', firstComma + 1);
    if (secondComma <= 0) return trimmed;
    return trimmed.substring(0, secondComma).trim();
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

  void _scrollToCardsConfirmacao() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 320), () {
        final ctx = _keySecaoCardsConfirmacao.currentContext;
        if (mounted && ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.3,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
          );
        }
      });
    });
  }

  void _scrollToSecaoNovidade() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 320), () {
        final ctx = _keySecaoNovidade.currentContext;
        if (mounted && ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.2,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
          );
        }
      });
    });
  }

  void _onMoradaFocusChanged() {
    if (_moradaFocusNode.hasFocus) {
      widget.onMoradaFocusChanged?.call(true);
      _scrollToSecaoMorada();
      if (!_carregandoSugestoes &&
          _sugestoesMorada.isEmpty &&
          _moradaController.text.trim().length >= _minSearchChars) {
        _onMoradaChanged();
      }
    } else {
      widget.onMoradaFocusChanged?.call(false);
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted && !_moradaFocusNode.hasFocus && !_moradaVerificada) {
          setState(() => _sugestoesMorada = []);
          widget.onSugestoesChanged?.call(false);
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
    if (currentText == _ultimoTextoMorada) return;
    _ultimoTextoMorada = currentText;
    if (_mostraSucesso && currentText == _ultimoEnderecoConfirmado) return;
    if (_mostraSucesso || _moradaVerificada || _mostraNome || _mostraMapa) {
      setState(() {
        _mostraSucesso = false;
        _moradaVerificada = false;
        _mostraNome = false;
        _mostraMapa = false;
        _moradaValida = false;
        _moradaNaoExiste = false;
      });
      widget.onNovidadeChanged?.call(false);
      widget.onCardsConfirmacaoChanged?.call(false);
    }
    _debounceTimer?.cancel();
    if (currentText.length < _minSearchChars) {
      if (mounted) {
        setState(() {
          _carregandoSugestoes = false;
          _sugestoesMorada = [];
        });
        widget.onSugestoesChanged?.call(false);
      }
      return;
    }
    if (mounted) {
      setState(() {
        _carregandoSugestoes = true;
        _sugestoesMorada = [];
      });
      widget.onSugestoesChanged?.call(false);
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
        widget.onSugestoesChanged?.call(sugestoes.isNotEmpty);
        if (sugestoes.isNotEmpty) _scrollToSecaoMorada();
      } catch (e) {
        if (mounted) {
          setState(() {
            _carregandoSugestoes = false;
            _sugestoesMorada = [];
          });
          widget.onSugestoesChanged?.call(false);
        }
      }
    });
  }

  Future<void> _quandoListaEstabelecimentosFicaVazia() async {
    setState(() {
      _estabelecimentoExistente = null;
      _mostraNome = true;
      _mostraMapa = true;
    });
    widget.onCardsConfirmacaoChanged?.call(false);
    widget.onNovidadeChanged?.call(true);
    _scrollToSecaoNovidade();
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
    setState(() {
      _carregandoSugestoes = false;
      _sugestoesMorada = [];
      _carregandoMorada = true;
      _moradaVerificada = false;
      _mostraSucesso = false;
      _mostraNome = false;
      _mostraMapa = false;
    });
    widget.onSugestoesChanged?.call(false);
    widget.onNovidadeChanged?.call(false);
    _shimmerController.repeat();
    _verificarMoradaNoBanco(
      endereco: selected,
      coordenadaOpenMaps:
          (lat != null && lon != null) ? LatLng(lat, lon) : null,
      jaValidadoOpenMaps: true,
    );
  }

  Future<void> _loadCategorias() async {
    final prefs = widget.preferencesService ?? _preferencesService;
    if (widget.preferencesService == null) {
      await prefs.init();
    }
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

  Future<void> _verificarMorada() async {
    FocusScope.of(context).unfocus();
    final endereco = _moradaController.text.trim();
    final moradaQuery = _extractMoradaQuery(endereco);
    _debounceTimer?.cancel();
    _sugestoesRequestId++;
    if (endereco.isEmpty || moradaQuery.length < _minSearchChars) return;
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
    widget.onSugestoesChanged?.call(false);
    widget.onNovidadeChanged?.call(false);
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

  Future<void> _verificarMoradaNoBanco({
    required String endereco,
    LatLng? coordenadaOpenMaps,
    bool jaValidadoOpenMaps = false,
  }) async {
    final categoriaId = _categoriaSelecionada;
    final moradaQuery = _extractMoradaQuery(endereco);

    if (categoriaId == null) {
      if (!mounted) return;
      _shimmerController.stop();
      setState(() {
        _carregandoMorada = false;
        _moradaVerificada = false;
      });
      return;
    }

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
        _showCheckIcon = true;
        final first = normalizados.first;
        final lat = double.tryParse(first['lat']?.toString() ?? '');
        final lon = double.tryParse(first['lon']?.toString() ?? '');
        _coordenadaVerificada = (lat != null && lon != null)
            ? LatLng(lat, lon)
            : coordenadaOpenMaps;
      });
      widget.onCardsConfirmacaoChanged?.call(true);
      _scrollToCardsConfirmacao();
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _showCheckIcon = false);
      });
      return;
    }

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
      widget.onNovidadeChanged?.call(true);
      _scrollToSecaoNovidade();
      return;
    }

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
    widget.onNovidadeChanged?.call(true);
    _scrollToSecaoNovidade();
  }

  Future<void> _continuar() async {
    if (!_moradaValida) return;
    final prefs = PreferencesService();
    await prefs.init();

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
    } else if (_estabelecimentoExistente != null) {
      id = EstabelecimentosService.extrairEstabelecimentoId(_estabelecimentoExistente!);
    }

    await prefs.setIndicacaoEstabelecimento(
      widget.etapa,
      _nomeController.text.trim(),
      _moradaController.text.trim(),
      id: id,
    );
    await OnboardingService(prefs)
        .patchStatus(indicationCompleted: widget.etapa);
    if (!mounted) return;

    final estabelecimento = resultadoAdicionar ?? _estabelecimentoExistente ?? {
      'nome': _nomeController.text.trim(),
      'morada': _moradaController.text.trim(),
    };
    widget.onSuccess(estabelecimento);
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
                      widget.onSugestoesChanged?.call(false);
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

  @override
  Widget build(BuildContext context) {
    final Widget content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(_rw(context, 12)),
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
                  borderRadius: BorderRadius.circular(_rw(context, 12)),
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
                    padding: EdgeInsets.only(right: _rw(context, 12)),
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
                  padding: EdgeInsets.symmetric(horizontal: _rw(context, 4)),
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
                      borderRadius: BorderRadius.circular(_rw(context, 12)),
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
                        hintText: widget.hintMorada,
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
                      padding: EdgeInsets.symmetric(horizontal: _rw(context, 4)),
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
                        child: const CircularProgressIndicator(strokeWidth: 2),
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
                        _sugestoesMorada.length > _maxSugestoesVisiveis;
                    final sugestoesVisiveis = hasMaisSugestoes
                        ? _sugestoesMorada
                            .take(_maxSugestoesVisiveis)
                            .toList()
                        : _sugestoesMorada;
                    return Container(
                      margin: EdgeInsets.only(top: _rh(context, 8)),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(_rw(context, 12)),
                        border: Border.all(color: const Color(0xFF9E9E9E), width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(_rw(context, 12)),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.of(context).size.height * 0.24,
                          ),
                          child: ListView.separated(
                            controller: _sugestoesScrollController,
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: sugestoesVisiveis.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: const Color(0xFFE0E0E0),
                            ),
                            itemBuilder: (context, index) =>
                                _buildSugestaoItem(
                              context,
                              sugestoesVisiveis[index],
                            ),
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
                  key: _keySecaoCardsConfirmacao,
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
                            widget.onCardsConfirmacaoChanged?.call(false);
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
                                if (_estabelecimentosEncontrados.isEmpty) {
                                  widget.onCardsConfirmacaoChanged?.call(false);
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
                        InkWell(
                          onTap: () {
                            TapFeedback.tap();
                            setState(() {
                              _moradaNaoExiste = false;
                              _moradaController.clear();
                            });
                          },
                          borderRadius: BorderRadius.circular(_rw(context, 12)),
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
                  key: _keySecaoNovidade,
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
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: _rw(context, 16),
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
                            height: MediaQuery.of(context).size.height * 0.20,
                            child: FlutterMap(
                              options: MapOptions(
                                center: _coordenadaVerificada ??
                                    _coordenadas[0],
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
                                          _coordenadas[0],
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
              if (!_mostraSucesso && _moradaValida)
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
        ],
    );
    if (widget.scrollController != null) {
      return SingleChildScrollView(
        controller: widget.scrollController,
        child: content,
      );
    }
    return content;
  }
}
