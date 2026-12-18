import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/api/api.dart';
import 'package:carris_passageiro/api/xp_ticket.dart';
import 'package:carris_passageiro/home/pages/checkin/widgets/empresa_card_checkin.dart';
import 'package:carris_passageiro/home/pages/favoritos/empresa_detalhe_page.dart';
import 'package:carris_passageiro/home/pages/profile_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/services/tickets_balance_notifier.dart';
import 'package:carris_passageiro/api/api_config.dart';

class CheckinBottomSheet extends StatefulWidget {
  const CheckinBottomSheet({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);
  final PreferencesService preferencesService;

  @override
  State<CheckinBottomSheet> createState() => _CheckinBottomSheetState();
}

class _CheckinBottomSheetState extends State<CheckinBottomSheet> {
  LatLng? _userLocation;
  List<Map<String, dynamic>> _estabelecimentosProximos = [];
  bool _loadingProximos = true;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchTerm = '';
  late final EstabelecimentosService _estabelecimentosService;
  final MapController _mapController = MapController();
  final ScrollController _scrollController = ScrollController();
  int _lastCenteredCardIndex = -1;
  ScrollController? _sheetScrollController;
  final DraggableScrollableController _draggableController =
      DraggableScrollableController();
  /// Quando true, oculta mapa/busca/listagem e mostra a mensagem de erro de check-in.
  bool _showingCheckinError = false;
  /// Índice do card em estado de loading (simulação de envio de check-in).
  int? _checkinLoadingIndex;
  bool _mapReady = false;
  /// Só segue os cards no mapa depois de o utilizador fazer scroll na lista.
  bool _followCardsOnMap = false;
  int? _bilhetesAtivos;

  static const double _sheetSizeNormal = 0.9;
  static const double _sheetSizeError = 0.38;

  /// Offset para colar o scroll com o campo de pesquisa no topo e empresas visíveis por baixo.
  /// Valor alto para rolar o conteúdo ao máximo para cima.
  static const double _kScrollOffsetWhenKeyboardOpen = 550.0;

  /// Largura aproximada de cada item na lista horizontal (card 340 + margens 8*2 + separador 12).
  static const double _kCardStepWidth = 340.0 + 16.0 + 12.0;

  @override
  void initState() {
    super.initState();
    _estabelecimentosService = EstabelecimentosService(widget.preferencesService);
    _loadUserLocation();
    _loadBilhetesAtivos();
    _searchController.addListener(() {
      if (mounted) {
        setState(() {
          _searchTerm = _searchController.text.trim();
          _lastCenteredCardIndex = -1;
        });
        // Ao filtrar, após o build mover lista para o primeiro e o mapa para esse estabelecimento
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _syncMapToVisibleEstablishment();
        });
      }
    });
    _searchFocusNode.addListener(_onSearchFocusChange);
    _scrollController.addListener(_onScrollEstablishments);
  }

  void _onSearchFocusChange() {
    if (!mounted) return;
    if (_searchFocusNode.hasFocus) {
      // Esperar o teclado abrir e o layout estabilizar, depois rolar ao máximo para cima
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted || _sheetScrollController == null) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _sheetScrollController == null) return;
          final position = _sheetScrollController!.positions.isNotEmpty
              ? _sheetScrollController!.position
              : null;
          final target = position != null
              ? _kScrollOffsetWhenKeyboardOpen.clamp(0.0, position.maxScrollExtent)
              : _kScrollOffsetWhenKeyboardOpen;
          _sheetScrollController!.animateTo(
            target,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
          );
        });
      });
    } else {
      // Remover o foco do input quando o teclado fechar, para ao clicar de novo o foco (e o scroll) acionar
      _searchFocusNode.unfocus();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _sheetScrollController == null) return;
        _sheetScrollController!.animateTo(
          0.0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  void _onScrollEstablishments() {
    if (!mounted || _userLocation == null || !_followCardsOnMap) return;
    final list = _filteredEstablishments;
    if (list.isEmpty) return;
    final position = _scrollController.position;
    final viewportWidth = position.viewportDimension;
    final scrollOffset = position.pixels;
    final center = scrollOffset + viewportWidth / 2;
    int index = (center / _kCardStepWidth).floor();
    if (index < 0) index = 0;
    if (index >= list.length) index = list.length - 1;
    if (index == _lastCenteredCardIndex) return;
    _lastCenteredCardIndex = index;
    _moveMapToEstablishmentAt(index);
  }

  /// Move o mapa para o estabelecimento no [index] da lista filtrada.
  void _moveMapToEstablishmentAt(int index) {
    final list = _filteredEstablishments;
    if (index < 0 || index >= list.length) return;
    final latLng = _latLngFromEstabelecimento(list[index]);
    if (latLng != null) {
      _mapController.move(latLng, 16);
    }
  }

  /// Chamado após mudar o filtro: coloca o primeiro card em vista e move o mapa para ele.
  void _syncMapToVisibleEstablishment() {
    final list = _filteredEstablishments;
    if (list.isEmpty) return;
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
    _lastCenteredCardIndex = 0;
    _moveMapToEstablishmentAt(0);
  }

  @override
  void dispose() {
    _draggableController.dispose();
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _scrollController.removeListener(_onScrollEstablishments);
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadBilhetesAtivos() async {
    await widget.preferencesService.init();
    final ativos = await XpService(widget.preferencesService).getAtivosAtuais();
    if (!mounted) return;
    setState(() => _bilhetesAtivos = ativos);
  }

  void _recenterOnUserIfNeeded() {
    if (!_mapReady || _userLocation == null || _followCardsOnMap) return;
    _mapController.move(_userLocation!, 16);
  }

  Future<void> _loadUserLocation() async {
    await widget.preferencesService.init();
    final lat = await widget.preferencesService.getUserLatitude();
    final lng = await widget.preferencesService.getUserLongitude();
    if (lat != null && lng != null && mounted) {
      setState(() => _userLocation = LatLng(lat, lng));
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );
      if (!mounted) return;
      await widget.preferencesService.setUserLocation(
        pos.latitude,
        pos.longitude,
      );
      setState(() => _userLocation = LatLng(pos.latitude, pos.longitude));
      _recenterOnUserIfNeeded();
    } catch (_) {
      if (_userLocation == null && mounted) {
        setState(() => _userLocation = const LatLng(38.7223, -9.1393));
      }
    }
    if (mounted) _loadEstabelecimentosProximos();
  }

  Future<void> _loadEstabelecimentosProximos() async {
    if (_userLocation == null || !mounted) return;
    setState(() => _loadingProximos = true);
    final list = await _estabelecimentosService.buscarMaisProximos(
      latitude: _userLocation!.latitude,
      longitude: _userLocation!.longitude,
      limit: 20,
      restringir: true,
      raio_km: 20,
    );
    if (!mounted) return;
    setState(() {
      _estabelecimentosProximos = list;
      _loadingProximos = false;
      _lastCenteredCardIndex = -1;
    });
  }

  List<Map<String, dynamic>> get _filteredEstablishments {
    if (_searchTerm.isEmpty) return _estabelecimentosProximos;
    final term = _searchTerm.toLowerCase();
    return _estabelecimentosProximos
        .where((e) =>
            (e['nome']?.toString().toLowerCase().contains(term) ?? false))
        .toList();
  }

  Future<void> _onEstouAquiCheckin(int cardIndex) async {
    if (_checkinLoadingIndex != null) return;
    setState(() => _checkinLoadingIndex = cardIndex);
    await widget.preferencesService.init();
    final consumo = await XpService(widget.preferencesService)
        .verificarEConsumirBilhetes(kXpTicketsCustoCheckin);
    if (!mounted) return;
    setState(() => _checkinLoadingIndex = null);
    if (!consumo.ok) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(consumo.mensagem ?? 'Operação cancelada.'),
        ),
      );
      return;
    }
    TicketsBalanceNotifier.instance.notifyTicketsConsumed();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Check-in registado.')),
    );
  }

  static double _notaFromApi(dynamic nota) {
    if (nota == null) return 0.0;
    if (nota is int) return (nota > 10 ? nota / 20.0 : nota.toDouble()).clamp(0.0, 5.0);
    if (nota is num) return nota.toDouble().clamp(0.0, 5.0);
    return (double.tryParse(nota.toString()) ?? 0.0).clamp(0.0, 5.0);
  }

  static int _reviewsFromApi(dynamic qnt) {
    if (qnt == null) return 0;
    if (qnt is int) return qnt;
    return int.tryParse(qnt.toString()) ?? 0;
  }

  static LatLng? _latLngFromEstabelecimento(Map<String, dynamic> e) {
    final lat = e['latitude']?.toString();
    final lng = e['longitude']?.toString();
    if (lat == null || lng == null) return null;
    final la = double.tryParse(lat);
    final lo = double.tryParse(lng);
    if (la == null || lo == null) return null;
    return LatLng(la, lo);
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final isErrorView = _showingCheckinError;
    return DraggableScrollableSheet(
      controller: _draggableController,
      initialChildSize: isErrorView ? _sheetSizeError : _sheetSizeNormal,
      minChildSize: isErrorView ? 0.28 : 0.5,
      maxChildSize: isErrorView ? 0.5 : 0.9,
      builder: (context, scrollController) {
        _sheetScrollController = scrollController;
        return Padding(
          padding: EdgeInsets.only(bottom: keyboardHeight),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: ListView(
              controller: scrollController,
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(context).padding.bottom + 24,
              ),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'Checkin',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 22,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (_showingCheckinError)
                _CheckinErrorView(
                  onDismiss: () {
                    setState(() => _showingCheckinError = false);
                    WidgetsBinding.instance
                        .addPostFrameCallback((_) {
                      _draggableController.animateTo(
                        _sheetSizeNormal,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    });
                  },
                )
              else ...[
                if (deveMostrarAvisoConsumoTickets(_bilhetesAtivos)) ...[
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7D6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset('assets/icons/ticket.png',
                            width: 22, height: 22),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Cada checkin consome 10 Tickets',
                            style: TextStyle(
                              color: Color(0xFFB89A00),
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: _userLocation == null
                        ? _CheckinMapSkeleton()
                        : FlutterMap(
                            mapController: _mapController,
                            options: MapOptions(
                              center: _userLocation,
                              zoom: 16,
                              interactiveFlags: InteractiveFlag.none,
                              onMapReady: () {
                                _mapReady = true;
                                _recenterOnUserIfNeeded();
                              },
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
                                    width: 22,
                                    height: 22,
                                    point: _userLocation!,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white, width: 2),
                                      ),
                                    ),
                                  ),
                                  ..._filteredEstablishments
                                      .map((e) => _latLngFromEstabelecimento(e))
                                      .whereType<LatLng>()
                                      .map((point) => Marker(
                                            width: 32,
                                            height: 40,
                                            point: point,
                                            child: Icon(
                                              Icons.location_on,
                                              color: Colors.red.shade700,
                                              size: 40,
                                            ),
                                          )),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE0E0E0)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Pesquise empresas com este nome',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      hintStyle: const TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _searchTerm.isEmpty
                      ? (_loadingProximos
                          ? 'A carregar...'
                          : _estabelecimentosProximos.isEmpty
                              ? 'Nenhum estabelecimento encontrado perto de si.'
                              : '${_estabelecimentosProximos.length} sítio(s) encontrado(s) com base na sua localização:')
                      : (_filteredEstablishments.isEmpty
                          ? 'Nenhum resultado para "$_searchTerm"'
                          : '${_filteredEstablishments.length} resultado(s) para "$_searchTerm":'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, _) {
                    final h = MediaQuery.of(context).size.height;
                    final cardsStripHeight = (h * 0.22).clamp(185.0, 230.0);
                    final list = _filteredEstablishments;
                    if (_loadingProximos) {
                      return SizedBox(
                        height: cardsStripHeight,
                        child: _CheckinCardsSkeleton(),
                      );
                    }
                    return SizedBox(
                      height: cardsStripHeight,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollUpdateNotification &&
                              notification.dragDetails != null) {
                            _followCardsOnMap = true;
                          }
                          return false;
                        },
                        child: ListView.separated(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, i) {
                          final e = list[i];
                          final nome = e['nome']?.toString() ?? '';
                          final morada = e['morada']?.toString() ?? '';
                          final fotoPrincipal =
                              e['foto_principal']?.toString();
                          final nota = _notaFromApi(e['nota']);
                          final reviews = _reviewsFromApi(e['qnt_avaliacoes']);
                          final abertoAgora = e['aberto_agora'] is bool
                              ? e['aberto_agora'] as bool?
                              : null;
                          final rawId = e['id'];
                          final id = rawId is int
                              ? rawId
                              : int.tryParse(rawId?.toString() ?? '0') ?? 0;
                          return GestureDetector(
                            onTap: () {
                              if (id > 0) {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        EmpresaDetalhePage(id: id),
                                  ),
                                );
                              }
                            },
                            child: EmpresaCardCheckin(
                              imageUrl: fotoPrincipal?.isNotEmpty == true
                                  ? fotoPrincipal
                                  : null,
                              nome: nome,
                              endereco: morada,
                              nota: nota,
                              reviews: reviews,
                              abertoAgora: abertoAgora,
                              isLoading: _checkinLoadingIndex == i,
                              onEstouAquiPressed: () => _onEstouAquiCheckin(i),
                            ),
                          );
                        },
                      ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      final overlayContext =
                          Navigator.of(context).overlay?.context;
                      Navigator.pop(context);
                      if (overlayContext != null &&
                          overlayContext.mounted) {
                        ProfilePage.showRegistarEstabelecimentoSheet(
                          overlayContext,
                          preferencesService: widget.preferencesService,
                        );
                      }
                    },
                    child: const Text(
                      'Não encontrou? Registe uma nova morada',
                      style: TextStyle(
                        color: Color(0xFF888888),
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        decoration: TextDecoration.underline,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        );
      },
    );
  }
}

/// Vista de erro ao tentar fazer check-in: banner rosa + texto explicativo.
class _CheckinErrorView extends StatelessWidget {
  const _CheckinErrorView({required this.onDismiss});

  final VoidCallback onDismiss;

  // Cores do anexo: fundo rosa claro, ícone/texto/X em rosa vivo
  static const Color _bannerBg = Color(0xFFFFE4E1);
  static const Color _iconBg = Color(0xFFE91E63);
  static const Color _textAndX = Color(0xFFE91E63);
  static const Color _paragraphColor = Color(0xFF333333);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _bannerBg,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Não foi possível fazer o Checkin',
                  style: TextStyle(
                    color: _textAndX,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Icon(
                    Icons.close,
                    color: _textAndX,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Texto referente ao erro, que pode ser: está longe do lugar, passou muito rápido, ou quanto tem menos de 20 minutos e não pode fazer checkin antes de 20 minutos.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _paragraphColor,
                fontSize: 14,
                height: 1.45,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Skeleton da área do mapa enquanto carrega a localização.
class _CheckinMapSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Icon(Icons.map_outlined, size: 48, color: Colors.grey[400]),
      ),
    );
  }
}

/// Skeleton da lista de cards de estabelecimentos (estilo EmpresaCardCheckin).
class _CheckinCardsSkeleton extends StatelessWidget {
  static const double _cardWidth = 340.0;
  static const double _thumbSize = 56.0;
  static const Color _skeletonColor = Color(0xFFE0E0E0);

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: 3,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, __) => _skeletonCard(),
    );
  }

  Widget _skeletonCard() {
    return Container(
      width: _cardWidth,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB0B0B0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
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
              Container(
                width: _thumbSize,
                height: _thumbSize,
                decoration: BoxDecoration(
                  color: _skeletonColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: _skeletonColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 12,
                      width: 180,
                      decoration: BoxDecoration(
                        color: _skeletonColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          height: 14,
                          width: 28,
                          decoration: BoxDecoration(
                            color: _skeletonColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ...List.generate(5, (_) => Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: _skeletonColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            )),
                        const SizedBox(width: 6),
                        Container(
                          height: 12,
                          width: 60,
                          decoration: BoxDecoration(
                            color: _skeletonColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 36,
            width: double.infinity,
            decoration: BoxDecoration(
              color: _skeletonColor,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }
}
