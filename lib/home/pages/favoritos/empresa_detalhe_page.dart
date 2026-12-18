import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/api/reservas_service.dart';
import 'package:carris_passageiro/models/estabelecimento_detalhe.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/home/pages/profile_page.dart';
import 'package:carris_passageiro/api/api_config.dart';

/// Converte valor vindo do JSON (List<dynamic> ou null) para List<String> sem cast direto.
List<String> _hashtagsToList(dynamic value) {
  if (value == null) return [];
  if (value is! List) return [];
  return value.map((e) => e?.toString() ?? '').toList();
}

/// Indica se [path] é URL (http/https). Evita passar URL para Image.asset().
bool _isNetworkUrl(String? path) {
  if (path == null || path.isEmpty) return false;
  final p = path.trim().toLowerCase();
  return p.startsWith('http://') || p.startsWith('https://');
}

/// Imagem a partir de URL (rede) ou caminho local (asset). Fallback em erro ou vazio.
Widget _imageFromUrlOrAsset(
  String? urlOrPath, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
  String fallback = 'assets/images/comercio.png',
}) {
  final path = urlOrPath?.trim();
  if (path == null || path.isEmpty) {
    return Image.asset(fallback, width: width, height: height, fit: fit);
  }
  if (_isNetworkUrl(path)) {
    return Image.network(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) =>
          Image.asset(fallback, width: width, height: height, fit: fit),
    );
  }
  return Image.asset(path, width: width, height: height, fit: fit);
}

class EmpresaDetalhePage extends StatefulWidget {
  /// ID do estabelecimento na API (default 1).
  final int id;
  /// Fallback: caminho do JSON no assets se a API falhar (ex.: assets/data/pizzaria_lisboa.json).
  final String? assetJsonPath;
  const EmpresaDetalhePage({
    Key? key,
    this.id = 1,
    this.assetJsonPath,
  }) : super(key: key);

  @override
  State<EmpresaDetalhePage> createState() => _EmpresaDetalhePageState();
}

/// Indica se o estabelecimento está aberto agora com base nos horários do atendimento.
bool _isAbertoAgora(AtendimentoDetalhe at) {
  final now = DateTime.now();
  final weekday = now.weekday; // 1=segunda .. 7=domingo
  final out = <int>[];
  for (final h in at.horarios) {
    final w = _diaToWeekdayAtendimento(h.dia);
    if (w == null || w != weekday) continue;
    if (!_parseHorarioAtendimento(h.horario, out)) continue;
    if (out.length < 4) continue;
    final startMin = out[0] * 60 + out[1];
    final endMin = out[2] * 60 + out[3];
    final nowMin = now.hour * 60 + now.minute;
    if (nowMin >= startMin && nowMin <= endMin) return true;
    return false;
  }
  return false;
}

int? _diaToWeekdayAtendimento(String dia) {
  final d = dia.toLowerCase();
  if (d.contains('segunda')) return 1;
  if (d.contains('terça') || d.contains('terca')) return 2;
  if (d.contains('quarta')) return 3;
  if (d.contains('quinta')) return 4;
  if (d.contains('sexta')) return 5;
  if (d.contains('sábado') || d.contains('sabado')) return 6;
  if (d.contains('domingo')) return 7;
  return null;
}

bool _parseHorarioAtendimento(String horario, List<int> outStartEnd) {
  final t = horario.trim().toLowerCase();
  if (t.startsWith('fechado')) return false;
  final match = RegExp(r'(\d{1,2})\s*:\s*(\d{2})\s*.*?(\d{1,2})\s*:\s*(\d{2})').firstMatch(horario);
  if (match == null) return false;
  outStartEnd.clear();
  outStartEnd.add(int.parse(match.group(1)!));
  outStartEnd.add(int.parse(match.group(2)!));
  outStartEnd.add(int.parse(match.group(3)!));
  outStartEnd.add(int.parse(match.group(4)!));
  return true;
}

class _EmpresaDetalhePageState extends State<EmpresaDetalhePage> {
  int _currentPage = 0;
  final PageController _pageController = PageController();
  EstabelecimentoDetalhe? _estabelecimento;
  bool _isFavorito = false;

  @override
  void initState() {
    super.initState();
    _loadEstabelecimento();
  }

  Future<void> _loadEstabelecimento() async {
    final prefs = PreferencesService();
    await prefs.init();
    final service = EstabelecimentosService(prefs);
    try {
      final map = await service.getDetalhe(widget.id);
      if (mounted && map != null) {
        setState(() {
          _estabelecimento = EstabelecimentoDetalhe.fromJson(map);
          _isFavorito = map['favoritado'] == true ||
              map['favorito'] == true ||
              map['is_favorito'] == true;
        });
        return;
      }
    } catch (_) {}
    // Fallback para asset se API falhar ou não retornar dados
    final path = widget.assetJsonPath ?? 'assets/data/pizzaria_lisboa.json';
    try {
      final data = await EstabelecimentoDetalhe.loadFromAsset(path);
      if (mounted) setState(() => _estabelecimento = data);
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  Future<void> _toggleFavorito() async {
    final prefs = PreferencesService();
    await prefs.init();
    final token = await prefs.getToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sessão expirada. Faça login para usar os favoritos.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final service = EstabelecimentosService(prefs);
    final acao = _isFavorito ? 'remover' : 'favoritar';
    final res = await service.favoritar(estabelecimentoId: widget.id, acao: acao);
    if (!mounted) return;
    if (res != null) {
      setState(() => _isFavorito = !_isFavorito);
    } else {
      final tokenAfter = await prefs.getToken();
      final sessionExpired = tokenAfter == null || tokenAfter.isEmpty;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sessionExpired
                ? 'Sessão expirada. Faça login novamente.'
                : (_isFavorito ? 'Erro ao remover dos favoritos.' : 'Erro ao adicionar aos favoritos.'),
          ),
          backgroundColor: Colors.red[700],
        ),
      );
    }
  }

  void _abrirMenuLateral() {
    final e = _estabelecimento;
    if (e == null) return;
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (context) => _MenuLateralEmpresa(
        estabelecimento: e,
        menuTop: 5,
        onSelect: (index) {
          Navigator.of(context).pop();
          if (index == 5) {
            Future.delayed(const Duration(milliseconds: 150), () {
              if (mounted) _abrirFotosBottomSheet();
            });
          } else if (index == 6) {
            Future.delayed(const Duration(milliseconds: 150), () {
              if (mounted) _abrirReservaBottomSheet();
            });
          } else if (index != null && index < 5 && _pageController.hasClients) {
            _pageController.animateToPage(index,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeInOut);
          }
        },
      ),
    );
  }

  void _abrirFotosBottomSheet() {
    final e = _estabelecimento;
    if (e == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FotosBottomSheet(estabelecimento: e),
    );
  }

  void _abrirReservaBottomSheet() {
    final e = _estabelecimento;
    if (e == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ReservaBottomSheet(
        estabelecimento: e,
        estabelecimentoId: widget.id,
        onReservaConfirm: (data) {
          Navigator.pop(sheetContext);
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => _ReservaSucessoBottomSheet(
              data: data,
              onMinhasReservas: () => ProfilePage.showReservasSheet(context),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = _estabelecimento;
    if (e == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF7F7F7),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Column(
          children: [
            // TOPO
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                        const SizedBox(width: 2),
                        const Text(
                          'Voltar',
                          style: TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Image.asset(
                        'assets/images/logo.png',
                        height: 40,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _abrirMenuLateral,
                    child: Image.asset(
                      'assets/images/ondas.png',
                      height: 28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              e.nome,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                color: Colors.black,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: _isAbertoAgora(e.atendimento) ? 'Aberto' : 'Fechado',
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isAbertoAgora(e.atendimento)
                                    ? const Color(0xFF4CAF50)
                                    : const Color(0xFFE53935),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: _toggleFavorito,
                            behavior: HitTestBehavior.opaque,
                            child: Icon(
                              _isFavorito ? Icons.thumb_up : Icons.thumb_up_outlined,
                              size: 26,
                              color: _isFavorito ? const Color(0xFFFFD600) : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        e.preco,
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Colors.black.withOpacity(0.7),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        e.enderecoTelefone,
                        style: const TextStyle(
                          fontWeight: FontWeight.w400,
                          fontSize: 14,
                          color: Color(0xFF444444),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: PageView(
                          controller: _pageController,
                          onPageChanged: (i) {
                            setState(() => _currentPage = i);
                          },
                          children: [
                            _EmpresaImagemDestaqueCard(estabelecimento: e),
                            _EmpresaAtendimentoCard(estabelecimento: e),
                            _EmpresaMapaCardInterativo(estabelecimento: e),
                            _EmpresaAvaliacoesCard(estabelecimento: e),
                            _EmpresaNovidadeCard(estabelecimento: e),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Indicadores de página (fora do container branco)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                    5,
                    (i) => Container(
                          width: _currentPage == i ? 20 : 10,
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: _currentPage == i
                                ? Colors.grey[700]
                                : Colors.grey[300],
                            borderRadius: BorderRadius.circular(
                                _currentPage == i ? 5 : 5),
                          ),
                        )),
              ),
            ),
            // Botão reservar fixo (fora do container branco)
            
          ],
        ),
      ),
    );
  }
}

class _MenuLateralEmpresa extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  final double menuTop;
  final void Function(int?)? onSelect;
  const _MenuLateralEmpresa({
    required this.estabelecimento,
    this.menuTop = 40,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.only(top: menuTop),
        child: FractionallySizedBox(
          widthFactor: 0.22,
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 12,
                    offset: Offset(-2, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 16),
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Center(
                          child: Image.asset('assets/images/ondas.png',
                              height: 28)),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/images/vote_est_1.png',
                              width: 38,
                              height: 38,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Color(0xFF1DBA4C),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => onSelect?.call(0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Text(
                          estabelecimento.nome.toLowerCase(),
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _MenuLateralItem(
                        icon: Icons.info_outline,
                        label: 'info',
                        onTap: () => onSelect?.call(1)),
                    _MenuLateralItem(
                        icon: Icons.map_outlined,
                        label: 'mapa',
                        onTap: () => onSelect?.call(2)),
                    _MenuLateralItem(
                        icon: Icons.star_border,
                        label: 'review',
                        onTap: () => onSelect?.call(3)),
                    _MenuLateralItem(
                        icon: Icons.photo_outlined,
                        label: 'fotos',
                        onTap: () => onSelect?.call(5)),
                    _MenuLateralItem(
                        icon: Icons.newspaper_outlined,
                        label: 'novidade',
                        onTap: () => onSelect?.call(4)),
                    _MenuLateralItem(
                        icon: Icons.event_available_outlined,
                        label: 'reserva',
                        onTap: () => onSelect?.call(6)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuLateralItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _MenuLateralItem({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26, color: Colors.black),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 13, color: Colors.black),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Widget da imagem grande com textos e botão sobrepostos
class _EmpresaImagemDestaqueCard extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _EmpresaImagemDestaqueCard({required this.estabelecimento});

  @override
  Widget build(BuildContext context) {
    final images = estabelecimento.imagensDestaque;
    final imageUrl = images.isNotEmpty ? images.first : 'assets/images/comercio.png';
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final imageWidget = _imageFromUrlOrAsset(
          imageUrl,
          width: width,
          height: height,
          fit: BoxFit.cover,
        );
        return SizedBox(
          width: double.infinity,
          height: height,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: imageWidget,
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                top: height * 0.45,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(22),
                      bottomRight: Radius.circular(22),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                        Colors.black.withOpacity(0.85),
                      ],
                      stops: const [0.0, 0.7, 1.0],
                    ),
                  ),
                ),
              ),
              // Conteúdo e botão sempre na base
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'categoria',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        estabelecimento.categoria,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 26,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'classificação',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        estabelecimento.classificacao.toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 32,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Widget do mapa interativo igual ao checklist
class _EmpresaMapaCardInterativo extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _EmpresaMapaCardInterativo({required this.estabelecimento});

  @override
  Widget build(BuildContext context) {
    final lat = estabelecimento.lat;
    final lng = estabelecimento.lng;
    final center = LatLng(lat, lng);
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final mapHeight = (availableHeight > 250)
            ? 200.0
            : (availableHeight - 8).clamp(120.0, 200.0);
        return SizedBox(
          width: double.infinity,
          height: availableHeight,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: mapHeight,
                  child: FlutterMap(
                    options: MapOptions(
                      center: center,
                      zoom: 15,
                      interactiveFlags: InteractiveFlag.all,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            ApiConfig.tileUrl,
                        userAgentPackageName: 'com.example.carris_passageiro',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            width: 40,
                            height: 40,
                            point: center,
                            child: Icon(Icons.location_on,
                                color: Colors.red, size: 40),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        estabelecimento.descricao,
                        style: const TextStyle(fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ...estabelecimento.paradasTransporte.map(
                        (p) => _ParadaInfo(
                          rua: p.rua,
                          linhas: p.linhas,
                          distancia: p.distancia,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Página 3: Avaliações
class _EmpresaAvaliacoesCard extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _EmpresaAvaliacoesCard({required this.estabelecimento});

  @override
  Widget build(BuildContext context) {
    final av = estabelecimento.avaliacoes;
    final nota = estabelecimento.classificacao;
    final destaque = av.destaque;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: double.infinity,
          height: constraints.maxHeight,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: const Color(0xFFE0E0E0), width: 1.2),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(nota.toStringAsFixed(1),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 22)),
                    const SizedBox(width: 4),
                    _EstrelasAvaliacao(nota: nota, tamanho: 22),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${EstabelecimentoDetalhe.formatarTotalAvaliacoes(estabelecimento.totalAvaliacoes)} Avaliações',
                        style: TextStyle(
                            fontSize: 15, color: Color(0xFF888888)),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: estabelecimento.totalAvaliacoes == 0
                      ? SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                'Ainda não há avaliações. Por favor volte mais tarde ou faça check-in no local para poder avaliar.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Color(0xFF666666),
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ...av.criterios.map(
                                (c) => _LinhaAvaliacao(label: c.label, nota: c.nota),
                              ),
                              const SizedBox(height: 16),
                              if (destaque != null)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Image.asset(
                                      'assets/images/avatar_frame.png',
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.contain,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            destaque.texto,
                                            style: const TextStyle(fontSize: 15),
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              _EstrelasAvaliacao(nota: destaque.nota, tamanho: 16),
                                              const SizedBox(width: 4),
                                              Text(destaque.nota.toStringAsFixed(1),
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 14)),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(destaque.nome,
                                                    style: const TextStyle(
                                                        fontWeight: FontWeight.w700,
                                                        fontSize: 13),
                                                    overflow: TextOverflow.ellipsis),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            destaque.cargo,
                                            style: const TextStyle(
                                                fontSize: 12, color: Color(0xFF888888)),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 14),
                              const Divider(
                                  height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
                              Center(
                                child: GestureDetector(
                                  onTap: () => _abrirAvaliacoesCompletas(context, estabelecimento),
                                  child: Text(
                                    'Ver mais avaliações',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      decoration: TextDecoration.underline,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _abrirAvaliacoesCompletas(
      BuildContext context, EstabelecimentoDetalhe estabelecimento) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AvaliacoesCompletasPage(estabelecimento: estabelecimento),
      ),
    );
  }
}

class _EstrelasAvaliacao extends StatelessWidget {
  final double nota;
  final double tamanho;
  const _EstrelasAvaliacao({required this.nota, required this.tamanho});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < nota.floor()) {
          return Icon(Icons.star, color: Colors.amber, size: tamanho);
        } else if (i >= nota.floor() && i < nota) {
          return Icon(Icons.star_half, color: Colors.amber, size: tamanho);
        } else {
          return Icon(Icons.star_border, color: Colors.amber, size: tamanho);
        }
      }),
    );
  }
}

class _LinhaAvaliacao extends StatelessWidget {
  final String label;
  final double nota;
  const _LinhaAvaliacao({required this.label, required this.nota});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
              width: 80,
              child: Text(label, style: const TextStyle(fontSize: 14))),
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F7F7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: nota / 5.0,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD600),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(nota.toStringAsFixed(1), style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

// Card de atendimento, comodidades e benefícios
class _EmpresaAtendimentoCard extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _EmpresaAtendimentoCard({required this.estabelecimento});

  @override
  Widget build(BuildContext context) {
    final at = estabelecimento.atendimento;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: double.infinity,
          height: constraints.maxHeight,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF7F7F7),
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('atendimento',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 20),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(at.status,
                      style: const TextStyle(fontSize: 15),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: () =>
                        _showHorarioAtendimentoBottomSheet(context, estabelecimento),
                    child: Text('Ver horário de atendimento',
                        style: TextStyle(
                            fontSize: 15,
                            color: Colors.black,
                            decoration: TextDecoration.underline),
                        textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: 16),
                  Divider(
                      height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
                  const Text('comodidades',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 20),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: const TextStyle(
                          fontSize: 15, color: Colors.black),
                      children: [
                        const TextSpan(
                            text: 'Disponível: ',
                            style: TextStyle(color: Color(0xFF1DBA4C))),
                        TextSpan(text: at.comodidades),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Divider(
                      height: 24, thickness: 0.7, color: Color(0xFFE0E0E0)),
                  const Text('benefícios',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 20),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  ...at.beneficios.map((b) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.titulo,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 15)),
                            Text(b.texto, style: const TextStyle(fontSize: 15)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showHorarioAtendimentoBottomSheet(
      BuildContext context, EstabelecimentoDetalhe estabelecimento) {
    final at = estabelecimento.atendimento;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(top: 8, bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E0E0),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                '${estabelecimento.nome} • Atendimento',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: at.horarios
                    .map((h) => _HorarioItem(h.dia, h.horario))
                    .toList(),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

// Widget para cada item de horário
class _HorarioItem extends StatelessWidget {
  final String dia;
  final String horario;

  const _HorarioItem(this.dia, this.horario);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Text(
          '$dia, $horario',
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black,
            fontWeight: FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

// Visual igual ao reserva_confirmada
class _ParadaInfo extends StatelessWidget {
  final String rua;
  final List<String> linhas;
  final String distancia;
  const _ParadaInfo({
    required this.rua,
    required this.linhas,
    required this.distancia,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rua,
            style: const TextStyle(
              color: Color(0xFF757575),
              fontWeight: FontWeight.w500,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: Center(
                  child: Icon(Icons.directions_bus, size: 22, color: Colors.black),
                ),
              ),
              ...linhas.map((l) => Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: SizedBox(
                      height: 24,
                      child: _LinhaChip(text: l),
                    ),
                  )),
              SizedBox(
                height: 24,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.chevron_right,
                        size: 20, color: Color(0xFFBDBDBD)),
                    const SizedBox(width: 2),
                    Icon(Icons.directions_walk, size: 20, color: Colors.black),
                    const SizedBox(width: 2),
                    Align(
                      alignment: Alignment.center,
                      child: Text(
                        distancia,
                        style: const TextStyle(
                          color: Color(0xFF757575),
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinhaChip extends StatelessWidget {
  final String text;
  const _LinhaChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD600),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

// Widget da página de novidades
class _EmpresaNovidadeCard extends StatefulWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _EmpresaNovidadeCard({required this.estabelecimento});

  @override
  State<_EmpresaNovidadeCard> createState() => _EmpresaNovidadeCardState();
}

class _EmpresaNovidadeCardState extends State<_EmpresaNovidadeCard> {
  int _selectedTab = 0; // 0: todas, 1: benefícios, 2: eventos

  // Sistema de curtidas
  final Map<String, bool> _curtidas = {};
  final Map<String, int> _contadorCurtidas = {};

  List<Map<String, dynamic>> get posts => widget.estabelecimento.posts;

  List<Map<String, dynamic>> get postsFiltrados {
    if (_selectedTab == 0) return posts;
    final categoria = _selectedTab == 1 ? 'benefícios' : 'eventos';
    return posts.where((post) => post['categoria'] == categoria).toList();
  }

  void _toggleCurtida(String postId) {
    setState(() {
      if (_curtidas[postId] == true) {
        _curtidas[postId] = false;
        final currentCount = _contadorCurtidas[postId] ?? 1;
        _contadorCurtidas[postId] = currentCount - 1;
      } else {
        _curtidas[postId] = true;
        _contadorCurtidas[postId] = (_contadorCurtidas[postId] ?? 0) + 1;
      }
    });
  }

  void _showPostBottomSheet(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildPostBottomSheet(item),
    );
  }

  Widget _buildPostBottomSheet(Map<String, dynamic> item) {
    final tipo = item['tipo'] as int;
    final nome = item['nome'] as String;
    final desc = item['desc'] as String;
    final avatar = item['avatar'] as String;
    final hashtags = (item['hashtags'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList();
    final promocao = item['promocao'] as Map<String, dynamic>?;
    final img = item['img'] as String?;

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
                item['id'] as String, nome, desc, avatar, img, hashtags)
          else if (tipo == 2)
            _buildTipo2BottomSheet(item['id'] as String, nome, desc, avatar,
                img, hashtags, promocao)
          else if (tipo == 3)
            _buildTipo3BottomSheet(
                item['id'] as String, nome, desc, avatar, hashtags)
        ],
      ),
    );
  }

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
                child: _imageFromUrlOrAsset(avatar, width: 50, height: 50),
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

          // Imagem principal
          if (img != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _imageFromUrlOrAsset(img, width: double.infinity, height: 200),
            ),
            const SizedBox(height: 16),
          ],

          // Descrição
          Text(
            desc,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF212121),
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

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
                child: _imageFromUrlOrAsset(avatar, width: 50, height: 50),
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

          // Hashtags
          if (hashtags != null && hashtags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: hashtags
                  .map((hashtag) => Text(
                        hashtag,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6A7278),
                          fontWeight: FontWeight.w500,
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Imagem principal
          if (img != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _imageFromUrlOrAsset(img, width: double.infinity, height: 200),
            ),
            const SizedBox(height: 16),
          ],

          // Descrição
          Text(
            desc,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF212121),
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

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
                child: _imageFromUrlOrAsset(avatar, width: 50, height: 50),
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

          // Hashtags
          if (hashtags != null && hashtags.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: hashtags
                  .map((hashtag) => Text(
                        hashtag,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6A7278),
                          fontWeight: FontWeight.w500,
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Descrição
          Text(
            desc,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF212121),
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),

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

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: double.infinity,
          height: constraints.maxHeight,
          child: Column(
            children: [
              // Abas de filtro (em cima, no lugar da imagem)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: _FiltroTab(
                        label: 'todas',
                        isSelected: _selectedTab == 0,
                        onTap: () => setState(() => _selectedTab = 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FiltroTab(
                        label: 'benefícios',
                        isSelected: _selectedTab == 1,
                        onTap: () => setState(() => _selectedTab = 1),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _FiltroTab(
                        label: 'eventos',
                        isSelected: _selectedTab == 2,
                        onTap: () => setState(() => _selectedTab = 2),
                      ),
                    ),
                  ],
                ),
              ),
              // Lista de posts
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: postsFiltrados.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final post = postsFiltrados[index];
                    return _PostCard(
                      post: post,
                      onTap: () => _showPostBottomSheet(post),
                      onLike: () => _toggleCurtida(post['id']),
                      isLiked: _curtidas[post['id']] ?? false,
                      likeCount: _contadorCurtidas[post['id']] ?? 0,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FiltroTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FiltroTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36, // Altura fixa para todos os botões
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F0F0) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isSelected ? const Color(0xFFCCCCCC) : const Color(0xFFE0E0E0),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1, // Força uma única linha
            overflow: TextOverflow.ellipsis, // Adiciona "..." se necessário
            style: TextStyle(
              fontSize: 13, // Reduzido um pouco para caber melhor
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? Colors.black : const Color(0xFF666666),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final VoidCallback onTap;
  final VoidCallback onLike;
  final bool isLiked;
  final int likeCount;

  const _PostCard({
    required this.post,
    required this.onTap,
    required this.onLike,
    required this.isLiked,
    required this.likeCount,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header do post
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar com indicador online
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: _imageFromUrlOrAsset(
                        post['avatar'] as String?,
                        width: 32,
                        height: 32,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2ECC40),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                // Nome e tempo
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            post['nome'],
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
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
                            '· 1h',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Hashtags (se existirem)
            if (post['hashtags'] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 4,
                  children: _hashtagsToList(post['hashtags'])
                      .map((hashtag) => Text(
                            hashtag,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6A7278),
                              fontWeight: FontWeight.w500,
                            ),
                          ))
                      .toList(),
                ),
              ),
            // Conteúdo do post
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    post['desc'],
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                ),
                if (post['img'] != null) ...[
                  const SizedBox(width: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: _imageFromUrlOrAsset(
                      post['img'] as String?,
                      width: 60,
                      height: 60,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            // Likes
            Row(
              children: [
                GestureDetector(
                  onTap: onLike,
                  child: Icon(
                    isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                    size: 16,
                    color: isLiked ? const Color(0xFFFFD600) : Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '$likeCount',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet de reserva: dados do atendimento (dias e horários), pickers roláveis, campos e botão.
/// Dados exibidos no bottom sheet de confirmação de reserva.
class _ReservaSucessoData {
  final String nomeEstabelecimento;
  final String? imagemUrl;
  final String dataLabel;
  final String horaLabel;
  final String pessoasLabel;
  final String nomeResponsavel;
  final String contactoResponsavel;
  final String reservaId;

  _ReservaSucessoData({
    required this.nomeEstabelecimento,
    this.imagemUrl,
    required this.dataLabel,
    required this.horaLabel,
    required this.pessoasLabel,
    required this.nomeResponsavel,
    required this.contactoResponsavel,
    this.reservaId = '1234',
  });
}

class _ReservaSucessoBottomSheet extends StatelessWidget {
  final _ReservaSucessoData data;
  /// Chamado ao tocar em "as minhas reservas": fecha este sheet e abre o sheet de listagem (mesmo do perfil).
  final VoidCallback? onMinhasReservas;

  const _ReservaSucessoBottomSheet({required this.data, this.onMinhasReservas});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '${data.nomeEstabelecimento} • Reserva',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 20,
                color: Color(0xFF212121),
              ),
            ),
            const SizedBox(height: 16),
            _buildCard(context),
            const SizedBox(height: 24),
            RichText(
              textAlign: TextAlign.left,
              text: const TextSpan(
                style: TextStyle(fontSize: 18, color: Color(0xFF212121), height: 1.3),
                children: [
                  TextSpan(text: 'reserva solicitada com '),
                  TextSpan(text: 'sucesso!', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu.',
              style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.4),
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  if (onMinhasReservas != null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => onMinhasReservas!());
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD600),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('as minhas reservas', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward, size: 22),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final imageUrl = data.imagemUrl ?? 'assets/images/comercio.png';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 60,
              height: 60,
              child: _imageFromUrlOrAsset(imageUrl, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: const TextStyle(
                            fontWeight: FontWeight.w400,
                            fontSize: 14,
                            color: Color(0xFF212121),
                          ),
                          children: [
                            TextSpan(text: '#${data.reservaId} • '),
                            TextSpan(
                              text: data.nomeEstabelecimento,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Icon(Icons.schedule_outlined, size: 18, color: Colors.grey[500]),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${data.dataLabel}, ${data.horaLabel}, ${data.pessoasLabel}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 13,
                    color: Color(0xFF616161),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${data.nomeResponsavel} (${data.contactoResponsavel})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w400,
                    fontSize: 13,
                    color: Color(0xFF616161),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReservaBottomSheet extends StatefulWidget {
  final EstabelecimentoDetalhe estabelecimento;
  final int estabelecimentoId;
  final void Function(_ReservaSucessoData data)? onReservaConfirm;

  const _ReservaBottomSheet({
    required this.estabelecimento,
    required this.estabelecimentoId,
    this.onReservaConfirm,
  });

  @override
  State<_ReservaBottomSheet> createState() => _ReservaBottomSheetState();
}

class _ReservaBottomSheetState extends State<_ReservaBottomSheet> {
  static const int _maxPessoas = 9;
  static const double _pickerHeight = 120;
  static const double _pickerItemExtent = 44;

  late List<_DataOption> _datas;
  late List<String> _horas;
  late List<String> _pessoasOptions;
  late int _selectedDataIndex;
  late int _selectedHoraIndex;
  late int _selectedPessoasIndex;
  final _nomeController = TextEditingController();
  final _contactoController = TextEditingController();
  bool _isEnviandoReserva = false;

  static const List<String> _monthNames = [
    'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
    'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
  ];

  /// Data selecionada é hoje?
  static bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  /// Horário "HH:mm" hoje está pelo menos 30 min à frente?
  static bool _horaIsAtLeast30MinFromNow(String hora) {
    final parts = hora.split(':');
    if (parts.length < 2) return true;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final now = DateTime.now();
    final then = DateTime(now.year, now.month, now.day, h, m);
    return then.difference(now).inMinutes >= 30;
  }

  /// Horas disponíveis: se a data selecionada for hoje, só horários >= now+30min.
  List<String> get _horasDisponiveis {
    if (_datas.isEmpty) return _horas;
    final selectedDate = _datas[_selectedDataIndex].date;
    if (!_isToday(selectedDate)) return _horas;
    final list = _horas.where((h) => _horaIsAtLeast30MinFromNow(h)).toList();
    return list.isEmpty ? _horas : list;
  }

  /// Formata "18:00" -> "6 P.M", "12:00" -> "12 P.M", "09:30" -> "9:30 A.M"
  static String _formatHoraLabel(String hora) {
    final parts = hora.split(':');
    if (parts.length < 2) return hora;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts[1];
    if (h == 12) return '12:${m} P.M';
    if (h > 12) return '${h - 12}:${m} P.M';
    if (h == 0) return '12:${m} A.M';
    return '$h:${m} A.M';
  }

  Future<void> _onReservar() async {
    final e = widget.estabelecimento;
    final dataOpt = _datas[_selectedDataIndex];
    final dataLabel = '${dataOpt.date.day} De ${_monthNames[dataOpt.date.month - 1]}';
    final horasList = _horasDisponiveis;
    final horaIndex = _selectedHoraIndex.clamp(0, horasList.length - 1);
    final horaStr = horasList[horaIndex];
    final horaLabel = _formatHoraLabel(horaStr);
    final pessoasLabel = _pessoasOptions[_selectedPessoasIndex];
    final nomeResp = _nomeController.text.trim();
    final contactoResp = _contactoController.text.trim();

    setState(() => _isEnviandoReserva = true);
    final prefs = PreferencesService();
    final reservasService = ReservasService(prefs);
    final dataApi = '${dataOpt.date.year}-${dataOpt.date.month.toString().padLeft(2, '0')}-${dataOpt.date.day.toString().padLeft(2, '0')}';
    final numeroPessoas = _selectedPessoasIndex + 1;

    final result = await reservasService.criarReserva(
      estabelecimentoId: widget.estabelecimentoId,
      data: dataApi,
      hora: horaStr,
      numeroPessoas: numeroPessoas,
      nomeResponsavel: nomeResp,
      contactoResponsavel: contactoResp,
    );

    if (!mounted) return;
    setState(() => _isEnviandoReserva = false);

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage ?? 'Não foi possível criar a reserva.'),
          backgroundColor: Colors.red[700],
        ),
      );
      return;
    }

    final reservaId = result.reserva?['id']?.toString() ?? '1234';
    final imagemUrl = e.imagensDestaque.isNotEmpty
        ? e.imagensDestaque.first
        : (e.fotos.isNotEmpty ? e.fotos.first.img : null);
    final successData = _ReservaSucessoData(
      nomeEstabelecimento: e.nome,
      imagemUrl: imagemUrl,
      dataLabel: dataLabel,
      horaLabel: horaLabel,
      pessoasLabel: pessoasLabel,
      nomeResponsavel: nomeResp,
      contactoResponsavel: contactoResp,
      reservaId: reservaId,
    );
    if (widget.onReservaConfirm != null) {
      widget.onReservaConfirm!(successData);
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Horário no JSON: "das 08:00 às 18:00" ou "fechado."
  static bool _parseHorario(String horario, List<int> outStartEnd) {
    final t = horario.trim().toLowerCase();
    if (t.startsWith('fechado')) return false;
    final match = RegExp(r'(\d{1,2})\s*:\s*(\d{2})\s*.*?(\d{1,2})\s*:\s*(\d{2})').firstMatch(horario);
    if (match == null) return false;
    outStartEnd.clear();
    outStartEnd.add(int.parse(match.group(1)!));
    outStartEnd.add(int.parse(match.group(2)!));
    outStartEnd.add(int.parse(match.group(3)!));
    outStartEnd.add(int.parse(match.group(4)!));
    return true;
  }

  /// Mapeia nome do dia para DateTime.weekday (1=segunda, 7=domingo).
  static int? _diaToWeekday(String dia) {
    final d = dia.toLowerCase();
    if (d.contains('segunda')) return 1;
    if (d.contains('terça') || d.contains('terca')) return 2;
    if (d.contains('quarta')) return 3;
    if (d.contains('quinta')) return 4;
    if (d.contains('sexta')) return 5;
    if (d.contains('sábado') || d.contains('sabado')) return 6;
    if (d.contains('domingo')) return 7;
    return null;
  }

  static String _weekdayAbbrev(int weekday) {
    const a = ['', 'seg.', 'ter.', 'qua.', 'qui.', 'sex.', 'sáb.', 'dom.'];
    return a[weekday];
  }

  @override
  void initState() {
    super.initState();
    final at = widget.estabelecimento.atendimento;
    final openWeekdays = <int>{};
    int startH = 8, startM = 0, endH = 18, endM = 0;
    for (final h in at.horarios) {
      final w = _diaToWeekday(h.dia);
      if (w == null) continue;
      final out = <int>[];
      if (_parseHorario(h.horario, out)) {
        openWeekdays.add(w);
        if (out.length >= 4) {
          startH = out[0];
          startM = out[1];
          endH = out[2];
          endM = out[3];
        }
      }
    }
    if (openWeekdays.isEmpty) {
      openWeekdays.addAll([1, 2, 3, 4, 5]);
      startH = 8;
      endH = 18;
    }
    final now = DateTime.now();
    _datas = [];
    for (var i = 0; i < 21; i++) {
      final d = now.add(Duration(days: i));
      if (openWeekdays.contains(d.weekday)) {
        _datas.add(_DataOption(
          date: d,
          label: '${_weekdayAbbrev(d.weekday)} ${d.day}/${d.month}',
        ));
      }
    }
    if (_datas.isEmpty) _datas.add(_DataOption(date: now, label: '${_weekdayAbbrev(now.weekday)} ${now.day}/${now.month}'));

    _horas = <String>[];
    for (var h = startH; h < endH || (h == endH && startM == 0 && endM == 0); h++) {
      for (var m = (h == startH ? startM : 0); m < 60; m += 30) {
        if (h > endH || (h == endH && m >= endM)) break;
        _horas.add('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}');
      }
    }
    if (_horas.isEmpty) _horas.addAll(['09:00', '10:00', '11:00', '12:00', '13:00', '18:00']);

    _pessoasOptions = List.generate(_maxPessoas, (i) => i == 0 ? '1 pessoa' : '${i + 1} pessoas');
    _selectedDataIndex = 0;
    _selectedHoraIndex = 0;
    _selectedPessoasIndex = 0;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _contactoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.estabelecimento;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '${e.nome} • Reserva',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 20,
                color: Color(0xFF212121),
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 0.8, color: Colors.grey[350]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.card_giftcard_outlined, color: const Color(0xFFB38600), size: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      e.atendimento.beneficios.isNotEmpty
                          ? 'nível ${e.atendimento.beneficios.first.nivel}: ${e.atendimento.beneficios.first.texto}'
                          : 'nível 2: 10% de desconto reservando pela app',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFB38600),
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 0.8, color: Colors.grey[350]),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(child: Text('data', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
                const Expanded(child: Text('hora', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
                const Expanded(child: Text('nº de pessoas', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: Color(0xFF616161), fontWeight: FontWeight.w500))),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: _pickerHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: (_pickerHeight - _pickerItemExtent) / 2,
                    height: _pickerItemExtent,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEEEEE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: _pickerHeight,
                          child: ListWheelScrollView.useDelegate(
                            itemExtent: _pickerItemExtent,
                            diameterRatio: 1.2,
                            physics: const FixedExtentScrollPhysics(),
                            onSelectedItemChanged: (i) => setState(() {
                              _selectedDataIndex = i;
                              final list = _horasDisponiveis;
                              _selectedHoraIndex = _selectedHoraIndex.clamp(0, list.length - 1);
                            }),
                            childDelegate: ListWheelChildBuilderDelegate(
                              childCount: _datas.length,
                              builder: (context, index) {
                                final selected = index == _selectedDataIndex;
                                return Center(
                                  child: Text(
                                    _datas[index].label,
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: selected ? const Color(0xFF212121) : Colors.grey[400],
                                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: _pickerHeight,
                        child: ListWheelScrollView.useDelegate(
                          itemExtent: _pickerItemExtent,
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) => setState(() => _selectedHoraIndex = i),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _horasDisponiveis.length,
                            builder: (context, index) {
                              final selected = index == _selectedHoraIndex;
                              return Center(
                                child: Text(
                                  _horasDisponiveis[index],
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: selected ? const Color(0xFF212121) : Colors.grey[400],
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: _pickerHeight,
                        child: ListWheelScrollView.useDelegate(
                          itemExtent: _pickerItemExtent,
                          diameterRatio: 1.2,
                          physics: const FixedExtentScrollPhysics(),
                          onSelectedItemChanged: (i) => setState(() => _selectedPessoasIndex = i),
                          childDelegate: ListWheelChildBuilderDelegate(
                            childCount: _pessoasOptions.length,
                            builder: (context, index) {
                              final selected = index == _selectedPessoasIndex;
                              return Center(
                                child: Text(
                                  _pessoasOptions[index],
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: selected ? const Color(0xFF212121) : Colors.grey[400],
                                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nomeController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Nome do responsável pela reserva *',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelStyle: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF424242),
                  fontWeight: FontWeight.w600,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFB38600), width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              ),
              style: const TextStyle(fontSize: 16, color: Color(0xFF212121)),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _contactoController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Contacto do responsável pela reserva *',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelStyle: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF424242),
                  fontWeight: FontWeight.w600,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0), width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFB38600), width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              ),
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: 16, color: Color(0xFF212121)),
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (context) {
                final canReservar = _nomeController.text.trim().isNotEmpty &&
                    _contactoController.text.trim().isNotEmpty &&
                    !_isEnviandoReserva;
                return SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: canReservar ? () => _onReservar() : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canReservar ? const Color(0xFFFFD600) : Colors.grey[400],
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: Colors.grey[400],
                      disabledForegroundColor: Colors.grey[600],
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isEnviandoReserva
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('reservar', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 22),
                            ],
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DataOption {
  final DateTime date;
  final String label;
  _DataOption({required this.date, required this.label});
}

class _FotosBottomSheet extends StatefulWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const _FotosBottomSheet({required this.estabelecimento});

  @override
  State<_FotosBottomSheet> createState() => _FotosBottomSheetState();
}

class _FotosBottomSheetState extends State<_FotosBottomSheet> {
  late String filtroSelecionado;
  late List<String> filtros;
  late List<FotoEstabelecimento> fotos;

  /// Remove duplicados (ex.: "mostrar todas" duas vezes) e coloca "mostrar todas" em primeiro.
  static List<String> _deduplicateFiltros(List<String> raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final s in raw) {
      final key = s.trim().toLowerCase();
      if (key.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      result.add(s.trim());
    }
    // Garantir que "mostrar todas" apareça só uma vez e em primeiro
    final idx = result.indexWhere((e) => e.toLowerCase() == 'mostrar todas');
    if (idx > 0) {
      result.removeAt(idx);
      result.insert(0, 'mostrar todas');
    } else if (idx < 0 && result.isNotEmpty) {
      result.insert(0, 'mostrar todas');
    } else if (result.isEmpty) {
      result.add('mostrar todas');
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    filtros = _deduplicateFiltros(widget.estabelecimento.filtrosFotos);
    filtroSelecionado = filtros.isNotEmpty ? filtros.first : 'mostrar todas';
    fotos = widget.estabelecimento.fotos;
  }

  List<FotoEstabelecimento> get fotosFiltradas {
    if (filtroSelecionado == 'mostrar todas') return fotos;
    return fotos.where((f) => f.filtro == filtroSelecionado).toList();
  }

  /// Exclui a foto principal da lista para não repetir no grid (em todos os álbuns).
  List<FotoEstabelecimento> get _fotosParaGrid {
    final principal = widget.estabelecimento.imagensDestaque.isNotEmpty
        ? widget.estabelecimento.imagensDestaque.first
        : null;
    if (principal == null || principal.isEmpty) return fotosFiltradas;
    return fotosFiltradas.where((f) => f.img != principal).toList();
  }

  /// Foto principal só como primeira célula em "mostrar todas"; nos álbuns não repete.
  bool get _temDestaqueNoGrid =>
      widget.estabelecimento.imagensDestaque.isNotEmpty &&
      filtroSelecionado.toLowerCase() == 'mostrar todas';

  @override
  Widget build(BuildContext context) {
    final alturaFixa = MediaQuery.of(context).size.height * 0.7;
    return SizedBox(
      height: alturaFixa,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding:
            const EdgeInsets.only(top: 12, left: 16, right: 16, bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              '${widget.estabelecimento.nome} • Fotos',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filtros.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selecionado = filtros[i] == filtroSelecionado;
                  return GestureDetector(
                    onTap: () => setState(() => filtroSelecionado = filtros[i]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selecionado
                              ? Color(0xFFFFD600)
                              : Color(0xFFCCCCCC),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        filtros[i],
                        style: TextStyle(
                          fontSize: 15,
                          color: selecionado ? Colors.black : Color(0xFF888888),
                          fontWeight:
                              selecionado ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Grid: foto principal só em "mostrar todas"; álbuns sem repetição da principal
            Expanded(
              child: GridView.builder(
                itemCount: (_temDestaqueNoGrid ? 1 : 0) + _fotosParaGrid.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, i) {
                  final urlOuPath = _temDestaqueNoGrid && i == 0
                      ? widget.estabelecimento.imagensDestaque.first
                      : _fotosParaGrid[_temDestaqueNoGrid ? i - 1 : i].img;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _imageFromUrlOrAsset(
                      urlOuPath,
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Página de avaliações completas
class AvaliacoesCompletasPage extends StatelessWidget {
  final EstabelecimentoDetalhe estabelecimento;
  const AvaliacoesCompletasPage({Key? key, required this.estabelecimento})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final av = estabelecimento.avaliacoes;
    final nota = estabelecimento.classificacao;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child:
                            const Icon(Icons.arrow_back, color: Colors.black),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${estabelecimento.nome} • Avaliações',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 20,
                                color: Colors.black,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              estabelecimento.enderecoCompleto,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF666666),
                              ),
                            ),
                            Text(
                              estabelecimento.telefone,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        nota.toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 24,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _EstrelasAvaliacao(nota: nota, tamanho: 24),
                      const SizedBox(width: 12),
                      Text(
                        '${EstabelecimentoDetalhe.formatarTotalAvaliacoes(estabelecimento.totalAvaliacoes)} Avaliações',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF888888),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: (estabelecimento.totalAvaliacoes == 0 || av.lista.isEmpty)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Ainda não há avaliações. Por favor volte mais tarde ou faça check-in no local para poder avaliar.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: Color(0xFF666666),
                            height: 1.4,
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ...av.lista.map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _AvaliacaoItem(
                              nome: a.nome,
                              cargo: a.cargo,
                              nota: a.nota,
                              texto: a.texto,
                              imagens: a.imagens,
                              util: a.util,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget para cada avaliação individual
class _AvaliacaoItem extends StatelessWidget {
  final String nome;
  final String cargo;
  final double nota;
  final String texto;
  final List<String> imagens;
  final int util;

  const _AvaliacaoItem({
    required this.nome,
    required this.cargo,
    required this.nota,
    required this.texto,
    required this.imagens,
    required this.util,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho da avaliação
          Row(
            children: [
              // Avatar do usuário
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: Color(0xFFF0F0F0),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    nome.split(' ').first[0],
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Informações do usuário
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: Colors.black,
                      ),
                    ),
                    Text(
                      cargo,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF888888),
                      ),
                    ),
                  ],
                ),
              ),
              // Nota
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _EstrelasAvaliacao(nota: nota, tamanho: 18),
                  const SizedBox(height: 4),
                  Text(
                    nota.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Texto da avaliação
          Text(
            texto,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black,
              height: 1.4,
            ),
          ),
          // Imagens (se houver)
          if (imagens.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: imagens.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _imageFromUrlOrAsset(
                    imagens[index],
                    width: 80,
                    height: 80,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Contador de utilidade
          Row(
            children: [
              const Text(
                'Isso foi útil?',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF888888),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.thumb_up_outlined,
                size: 18,
                color: Color(0xFF888888),
              ),
              const SizedBox(width: 4),
              Text(
                util.toString(),
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF888888),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
