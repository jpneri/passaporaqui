import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:carris_passageiro/api/api.dart';
import 'package:carris_passageiro/home/pages/mapa/widgets/draggable_mapa_bottom_sheet.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/widgets/top_profile_header.dart';

class MapaPage extends StatefulWidget {
  final VoidCallback? onOpenProfile;
  final PreferencesService preferencesService;
  final int selectedTabIndex;
  final int mapTabIndex;

  const MapaPage({
    Key? key,
    this.onOpenProfile,
    required this.preferencesService,
    required this.selectedTabIndex,
    required this.mapTabIndex,
  }) : super(key: key);

  @override
  State<MapaPage> createState() => _MapaPageState();
}

class _MapaPageState extends State<MapaPage> {
  bool isDarkMap = false;
  bool showUndergroundExplanation = true;
  final mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  String _searchTerm = '';
  bool _isBottomSheetMinimized = false;

  Position? _currentPosition;
  bool _locationPermissionGranted = false;
  bool _isRequesting = false;
  bool _mapReady = false;
  StreamSubscription<Position>? _positionStream;

  List<Map<String, dynamic>> _estabelecimentosProximos = [];
  bool _loadingProximos = true;

  /// Filtros atuais para a API busca_mapa_filtro (null = só lat/lng).
  Map<String, dynamic>? _filtrosMap;
  /// Labels selecionados na UI para reabrir FiltroMapas com estado correto.
  Set<String> _filtrosSelecionadosLabels = {};

  late final EstabelecimentosService _estabelecimentosService;
  Timer? _searchDebounce;

  /// Converte os labels do FiltroMapas para o objeto [filtros] da API.
  static Map<String, dynamic> filtrosFromSelecionados(Set<String> sel) {
    const categorias = [
      'todas', 'portuguesa', 'italiana', 'brasileira', 'japonesa', 'chinesa',
      'fast food', 'indiana', 'vegetariana', 'pequeno-almoço', 'mexicana',
      'doces', 'pastelaria'
    ];
    const regioes = [
      'perto de mim', 'alcochete', 'almada', 'amadora', 'barreiro', 'cascais',
      'lisboa', 'loures', 'mafra', 'moita', 'montijo', 'odivelas', 'oeiras',
      'palmela', 'seixal', 'sesimbra', 'setúbal', 'sintra', 'vila franca de xira'
    ];
    String categoria = 'todas';
    for (final c in categorias) {
      if (c != 'todas' && sel.contains(c)) {
        categoria = c;
        break;
      }
    }
    final regiao = regioes.where(sel.contains).toList();
    return {
      'aberto_agora': sel.contains('aberto agora'),
      'aceita_reserva': sel.contains('aceita reserva'),
      'com_beneficios': sel.contains('com benefícios para mim'),
      'pet_friendly': sel.contains('pet friendly'),
      'opcoes_veganas': sel.contains('opções veganas'),
      'opcoes_vegetarianas': sel.contains('opções vegetarianas'),
      'opcoes_sem_glutem': sel.contains('opções sem glúten'),
      'opcoes_sem_lactose': sel.contains('opções sem lactose'),
      'categoria': categoria,
      'regiao': regiao,
    };
  }

  @override
  void initState() {
    super.initState();
    isDarkMap = false;
    _estabelecimentosService = EstabelecimentosService(widget.preferencesService);
    _loadPreferences();
    _checkLocationPermission();
    _loadEstabelecimentosProximos();
    _searchFocusNode.addListener(_onSearchFocusChange);
  }

  @override
  void didUpdateWidget(MapaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedTabIndex != widget.mapTabIndex &&
        widget.selectedTabIndex == widget.mapTabIndex) {
      _loadEstabelecimentosProximos();
    }
  }

  Future<void> _loadEstabelecimentosProximos({String? termo}) async {
    if (!mounted) return;
    setState(() {
      _loadingProximos = true;
    });
    await widget.preferencesService.init();
    final lat = await widget.preferencesService.getUserLatitude();
    final lng = await widget.preferencesService.getUserLongitude();
    if (lat == null || lng == null || !mounted) {
      setState(() {
        _loadingProximos = false;
        _estabelecimentosProximos = [];
      });
      return;
    }
    final termoTrim = termo?.trim();
    final list = await _estabelecimentosService.buscaMapaFiltro(
      latitude: lat,
      longitude: lng,
      filtros: (termoTrim == null || termoTrim.isEmpty) ? _filtrosMap : null,
      tipoMapa: isDarkMap ? 'underground' : null,
      termo: termoTrim?.isEmpty == true ? null : termoTrim,
    );
    if (!mounted) return;
    setState(() {
      _estabelecimentosProximos = list;
      _loadingProximos = false;
    });
  }

  void _onFiltersApplied(Set<String> selecionados) {
    _filtrosSelecionadosLabels = Set.from(selecionados);
    _filtrosMap = selecionados.isEmpty
        ? null
        : filtrosFromSelecionados(selecionados);
    _loadEstabelecimentosProximos();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _positionStream?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchFocusChange() {
    if (_searchFocusNode.hasFocus && _isBottomSheetMinimized) {
      setState(() {
        _isBottomSheetMinimized = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchTerm = value;
      if (isDarkMap && value.isEmpty) {
        _isBottomSheetMinimized = true;
      }
    });
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      final termo = value.trim();
      if (termo.isEmpty) {
        _loadEstabelecimentosProximos();
      } else {
        _loadEstabelecimentosProximos(termo: termo);
      }
    });
  }

  void _minimizeBottomSheet() {
    print('Minimizando bottom sheet...'); // Debug
    setState(() {
      _isBottomSheetMinimized = true;
    });
  }

  void _resetBottomSheetMinimization() {
    setState(() {
      _isBottomSheetMinimized = false;
    });
  }

  Future<void> _loadPreferences() async {
    final shouldShow =
        await PreferencesService.shouldShowUndergroundExplanation();
    if (mounted) {
      setState(() {
        showUndergroundExplanation = shouldShow;
      });
    }
  }

  Future<void> _hideExplanation() async {
    await PreferencesService.setShowUndergroundExplanation(false);
    if (mounted) {
      setState(() {
        showUndergroundExplanation = false;
        _isBottomSheetMinimized = false; // Abre a aba "Por Perto" igual ao mapa oficial
      });
    }
  }

  Future<void> _checkLocationPermission() async {
    final status = await Permission.locationWhenInUse.status;
    if (!mounted) return;
    setState(() {
      _locationPermissionGranted = status.isGranted;
    });
    if (status.isGranted) {
      _getCurrentLocation();
      _startLocationUpdates();
    }
  }

  Future<void> _requestLocationPermission() async {
    setState(() {
      _isRequesting = true;
    });
    final status = await Permission.locationWhenInUse.request();
    if (!mounted) return;
    setState(() {
      _locationPermissionGranted = status.isGranted;
      _isRequesting = false;
    });
    if (status.isGranted) {
      _getCurrentLocation();
      _startLocationUpdates();
    }
  }

  void _moveToCurrentPosition() {
    if (_mapReady && _currentPosition != null && mounted) {
      mapController.move(
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        mapController.camera.zoom,
      );
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.bestForNavigation);
      if (!mounted) return;
      await widget.preferencesService.setUserLocation(
        position.latitude,
        position.longitude,
      );
      setState(() {
        _currentPosition = position;
      });
      _moveToCurrentPosition();
    } catch (e) {
      // Pode tratar erro se necessário
    }
  }

  void _startLocationUpdates() {
    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
      ),
    ).listen((Position position) async {
      await widget.preferencesService.setUserLocation(
        position.latitude,
        position.longitude,
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
      });
      _moveToCurrentPosition();
    });
  }

  // Cores personalizadas para o mapa
  static const backgroundColor = Color(0xFF1f252c);
  static const waterColor = Color(0xFF1a2632);
  static const parkColor = Color(0xFF243038);
  static const buildingColor = Color(0xFF2b363f);
  static const streetColor = Color(0xFF3d4a54);
  static const mainStreetColor = Color(0xFF4d5d69);
  static const textColor = Color(0xFF8b98a3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _locationPermissionGranted
          ? Stack(
              children: [
                // Mapa
                Positioned.fill(
                  child: FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      center: _currentPosition != null
                          ? LatLng(_currentPosition!.latitude,
                              _currentPosition!.longitude)
                          : LatLng(38.7223, -9.1393),
                      zoom: 16,
                      interactiveFlags: InteractiveFlag.all,
                      onTap: (_, __) {
                        _minimizeBottomSheet();
                      },
                      onMapReady: () {
                        setState(() {
                          _mapReady = true;
                        });
                        _moveToCurrentPosition();
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: isDarkMap
                            ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                            : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        subdomains: isDarkMap ? ['a', 'b', 'c', 'd'] : [],
                        userAgentPackageName: 'com.example.carris_passageiro',
                      ),
                      if (_currentPosition != null)
                        MarkerLayer(
                          rotate: true,
                          markers: [
                            Marker(
                              width: 40.0,
                              height: 40.0,
                              point: LatLng(_currentPosition!.latitude,
                                  _currentPosition!.longitude),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: Image.asset(
                                  'assets/icons/registrar_estabelecimentos.png',
                                  width: 40,
                                  height: 40,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                // Topo fixo
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: TopProfileHeader(
                    onTap: widget.onOpenProfile,
                    height: 140,
                    preferencesService: widget.preferencesService,
                  ),
                ),
                // Bloco branco agrupando abas, busca e layers
                Positioned(
                  top: 120,
                  left: 0,
                  right: 0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color:
                            isDarkMap ? const Color(0xFF23232A) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.07),
                            blurRadius: 12,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Linha superior: abas e layers
                          Row(
                            children: [
                              // Aba esquerda: Mapa Oficial
                              Expanded(
                                flex: isDarkMap
                                    ? 2
                                    : 3, // Fica mais equilibrado no underground
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      isDarkMap = false;
                                    });
                                    _loadEstabelecimentosProximos();
                                  },
                                  child: Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.only(
                                                                topLeft: const Radius.circular(18),
                                        bottomLeft: const Radius.circular(18),
                                        topRight: isDarkMap
                                            ? Radius.zero
                                            : const Radius.circular(0),
                                        bottomRight: isDarkMap
                                            ? Radius.zero
                                            : const Radius.circular(0),
                                      ),
                                    ),
                                    alignment: Alignment.centerLeft,
                                    padding: const EdgeInsets.only(
                                        left: 20, right: 8),
                                    child: Text(
                                      'mapa oficial',
                                      style: TextStyle(
                                        fontWeight: !isDarkMap
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                        fontSize: 13,
                                        color: !isDarkMap
                                            ? Colors.black
                                            : Colors.grey[500],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Aba do texto "mapa underground" + ícone (só aparece no modo underground)
                              if (isDarkMap)
                                Expanded(
                                  flex: 4, // soma do texto + ícone
                                  child: GestureDetector(
                                    onTap: () {
                                        setState(() {
                                        isDarkMap = true;
                                        _searchController.clear();
                                        _searchTerm = '';
                                      });
                                      _loadEstabelecimentosProximos();
                                    },
                                    child: Container(
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF23232A),
                                        borderRadius: const BorderRadius.only(
                                          topRight: Radius.circular(18),
                                          bottomRight: Radius.circular(18),
                                        ),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      padding: const EdgeInsets.only(
                                          left: 0, right: 16),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(left: 16),
                                            child: Text(
                                              'mapa underground',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          Image.asset(
                                            'assets/icons/fi-rr-layers.png',
                                            width: 22,
                                            height: 22,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              if (!isDarkMap)
                                Expanded(
                                  flex: 1,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        isDarkMap = true;
                                        _searchController.clear();
                                        _searchTerm = '';
                                      });
                                      _loadEstabelecimentosProximos();
                                    },
                                    child: Container(
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3F3F3),
                                        borderRadius: const BorderRadius.only(
                                          topRight: Radius.circular(18),
                                          bottomRight: Radius.circular(18),
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Image.asset(
                                        'assets/icons/fi-rr-layers.png',
                                        width: 22,
                                        height: 22,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          // Adiciona o campo de busca visual logo abaixo das abas
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _searchController,
                                        focusNode:
                                            _searchFocusNode, // Adicionado
                                        onChanged: _onSearchChanged,
                                        decoration: InputDecoration(
                                          hintText: 'onde quer ir?',
                                          border: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 16, vertical: 14),
                                          hintStyle: TextStyle(
                                            color: isDarkMap
                                                ? Colors.white70
                                                : Colors.black54,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                        style: TextStyle(
                                          color: isDarkMap
                                              ? Colors.white
                                              : Colors.black,
                                          fontSize: 18,
                                        ),
                                        onTap: () {
                                          if (_isBottomSheetMinimized) {
                                            setState(() {
                                              _isBottomSheetMinimized = false;
                                            });
                                          }
                                        }, // Garante que ao clicar também expande
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(right: 16),
                                      child: Image.asset('assets/icons/garfo.png',
                                        width: 24,
                                        height: 24,
                                        color: isDarkMap
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                // Linha grossa cinza abaixo do campo
                                Container(
                                  margin: const EdgeInsets.only(top: 0),
                                  height: 2,
                                  width: double.infinity,
                                  color: const Color(0xFFE0E0E0),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Bottom sheet draggable
                DraggableMapaBottomSheet(
                  isDarkMap: isDarkMap,
                  searchTerm: _searchTerm,
                  isBottomSheetMinimized: _isBottomSheetMinimized,
                  onResetMinimization: _resetBottomSheetMinimization,
                  estabelecimentosProximos: _estabelecimentosProximos,
                  loadingProximos: _loadingProximos,
                  onApplyFilters: _onFiltersApplied,
                  initialFiltrosLabels: _filtrosSelecionadosLabels,
                ),
                // Explicação sobre o mapa underground
                if (isDarkMap && showUndergroundExplanation)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 100,
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(
                          color: Color(0xFF23232A),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'explicação sobre o\nmapa underground',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 24,
                                  ),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: _hideExplanation,
                                child: const Icon(Icons.close,
                                    color: Colors.white, size: 28),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_off,
                        size: 64, color: Colors.grey),
                    const SizedBox(height: 24),
                    const Text(
                      'Para usar esta função, ative a localização do dispositivo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 18,
                          color: Colors.black54,
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed:
                          _isRequesting ? null : _requestLocationPermission,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFD600),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            vertical: 18, horizontal: 32),
                      ),
                      child: _isRequesting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.black),
                            )
                          : const Text(
                              'Ativar localização',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 16),
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
