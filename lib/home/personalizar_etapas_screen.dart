import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/home/titulo_desbloqueado_screen.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class PersonalizarEtapasScreen extends StatefulWidget {
  final bool desativarVideo;
  final PreferencesService preferencesService;
  /// Passo inicial ao retomar (0 = 1/3, 1 = 2/3, 2 = 3/3).
  final int initialStep;
  /// Preenchimento da API ao retomar (opcional).
  final Set<String>? initialFrequenta;
  final Set<String>? initialVisitara;
  final String? initialFrequencia;
  const PersonalizarEtapasScreen({
    Key? key,
    this.desativarVideo = false,
    required this.preferencesService,
    this.initialStep = 0,
    this.initialFrequenta,
    this.initialVisitara,
    this.initialFrequencia,
  }) : super(key: key);

  @override
  State<PersonalizarEtapasScreen> createState() =>
      _PersonalizarEtapasScreenState();
}

class _PersonalizarEtapasScreenState extends State<PersonalizarEtapasScreen>
    with SingleTickerProviderStateMixin {
  int _step = 0;
  VideoPlayerController? _controller;
  bool _isVideoInitialized = false;

  /// Lista fixa apenas como fallback quando a API de options não está disponível.
  final List<String> _municipios = [
    'Amadora',
    'Oeiras',
    'Sintra',
    'Cascais',
    'Lisboa',
    'Mafra',
    'Vila Franca de Xira',
    'Odivelas',
    'Loures',
    'Almada',
    'Seixal',
    'Sesimbra',
    'Alcochete',
    'Moita',
    'Monjito',
    'Palmela',
    'Setúbal',
    'Barreiro',
  ];
  List<MunicipioOption>? _municipiosFromApi;
  /// True até a lista de municípios estar definida (API ou fallback); evita mostrar lista fixa e depois trocar.
  bool _municipiosLoading = true;
  Set<String> _frequenta = {};
  Set<String> _visitara = {};
  FrequenciaUso? _frequencia;

  @override
  void initState() {
    super.initState();
    _step = (widget.initialStep).clamp(0, 2);
    if (widget.initialFrequenta != null && widget.initialFrequenta!.isNotEmpty) {
      _frequenta = Set<String>.from(widget.initialFrequenta!);
    }
    if (widget.initialVisitara != null && widget.initialVisitara!.isNotEmpty) {
      _visitara = Set<String>.from(widget.initialVisitara!);
    }
    if (widget.initialFrequencia != null && widget.initialFrequencia!.isNotEmpty) {
      _frequencia = FrequenciaUso.fromApi(widget.initialFrequencia);
    }
    // Configura a barra de status para ter ícones brancos
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    print('[DEBUG] PersonalizarEtapasScreen initState');

    if (!widget.desativarVideo) {
      _initVideo();
    }
    // Carrega municípios da API (GET options); só mostramos o passo quando estiver carregado (evita troca fixo → dinâmico).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final options = await OnboardingService(widget.preferencesService).getOnboardingOptions();
      if (mounted) {
        setState(() {
          _municipiosFromApi = options?.municipios;
          _municipiosLoading = false;
        });
      }
    });
    // Regista step 1 quando o utilizador está no 1.º ecrã (ao entrar)
    if (_step == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await OnboardingService(widget.preferencesService).patchStatus(onboardingStep: 1);
      });
    }
  }

  /// Lista de nomes para mostrar na UI: da API se disponível, senão fallback fixo.
  List<String> get _municipiosList =>
      _municipiosFromApi?.map((m) => m.nome).toList() ?? _municipios;

  Future<void> _initVideo() async {
    if (_isVideoInitialized) return;

    print('[DEBUG] Inicializando vídeo');
    try {
      _controller = VideoPlayerController.asset('assets/images/parte1.mp4');
      await _controller!.initialize();
      _controller!.setLooping(false);
      _controller!.setVolume(0);

      // Inicialmente pausado no primeiro frame
      await _controller!.seekTo(Duration.zero);
      await _controller!.pause();

      setState(() {
        _isVideoInitialized = true;
      });

      print('[DEBUG] Vídeo inicializado com sucesso');
    } catch (e) {
      print('[ERRO] Falha ao inicializar vídeo: $e');
      setState(() {});
    }
  }

  Future<void> _nextStep() async {
    final onboardingService = OnboardingService(widget.preferencesService);
    final municipios = _municipiosFromApi;
    final idsFrequentes = municipios != null && municipios.isNotEmpty
        ? OnboardingService.idsFromNames(_frequenta.toList(), municipios)
        : null;
    final idsInteresse = municipios != null && municipios.isNotEmpty
        ? OnboardingService.idsFromNames(_visitara.toList(), municipios)
        : null;

    if (_step < 2) {
      // Ao sair do passo N, registamos step N+1 (utilizador está a entrar no passo N+1) e enviamos os dados até agora
      print('[DEBUG] Avançando para próxima etapa ($_step -> ${_step + 1})');
      if (_step == 0) {
        await onboardingService.patchStatus(
          onboardingStep: 2,
          municipiosFrequentes: idsFrequentes?.isNotEmpty == true ? idsFrequentes : null,
        );
      } else if (_step == 1) {
        await onboardingService.patchStatus(
          onboardingStep: 3,
          municipiosFrequentes: idsFrequentes?.isNotEmpty == true ? idsFrequentes : null,
          municipiosInteresse: idsInteresse?.isNotEmpty == true ? idsInteresse : null,
        );
      }
      if (!mounted) return;
      setState(() {
        _step++;
      });

      if (!widget.desativarVideo && _controller != null) {
        if (_step == 1) {
          // Na segunda etapa, dá play no vídeo
          await _controller!.play();
        } else if (_step == 2) {
          // Na terceira etapa, pausa o vídeo
          await _controller!.pause();
        }
      }
    } else {
      print('[DEBUG] Finalizando fluxo de etapas (etapa 3 - concluir)');
      final ok = await onboardingService.patchStatus(
        onboardingStep: 3,
        onboardingStatus: 'Completado',
        municipiosFrequentes: idsFrequentes?.isNotEmpty == true ? idsFrequentes : null,
        municipiosInteresse: idsInteresse?.isNotEmpty == true ? idsInteresse : null,
        frequenciaUso: _frequencia?.apiValue,
      );
      if (!mounted) return;
      if (ok) {
        await _goToMainNavigation();
      } else {
        print('[DEBUG] PATCH etapa 3 falhou; não avançar para a próxima tela');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível concluir. Tente novamente.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  static bool _isLowEndDevice(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.shortestSide < 400 || size.height < 700;
  }

  Future<void> _goToMainNavigation() async {
    widget.preferencesService.setHasCompletedPersonalization(true);
    if (!_isLowEndDevice(context)) {
      try {
        await precacheImage(
          const AssetImage('assets/images/animacao.gif'),
          context,
        ).timeout(const Duration(seconds: 3), onTimeout: () {});
      } catch (_) {}
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => TituloDesbloqueadoScreen(
          preferencesService: widget.preferencesService,
        ),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    print('[DEBUG] Dispose PersonalizarEtapasScreen');
    _controller?.dispose();
    // Restaura o estilo padrão da barra de status ao sair da tela
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    );
    super.dispose();
  }

  Widget _buildVideoArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double areaWidth = constraints.maxWidth;
        final double areaHeight = _rh(context, 330);
        return Container(
          width: areaWidth,
          height: areaHeight,
          color: const Color(0xFF0b4946),
          child: widget.desativarVideo
              ? Center(
                  child: Text(
                    'Vídeo desativado',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : _controller != null && _isVideoInitialized
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(_rw(context, 16)),
                      child: FittedBox(
                        fit: BoxFit.cover,
                        //alinhamento do vídeo/imagem para baixo de uma maneira bem precisa
                        alignment: Alignment(0, 0.5), // Ajuste para alinhar o vídeo/imagem para baixo
                        child: SizedBox(
                          width: _controller!.value.size.width,
                          height: _controller!.value.size.height,
                          child: VideoPlayer(_controller!),
                        ),
                      ),
                    )
                  : null,
        );
      },
    );
  }
  
  Widget _buildMunicipiosLoading() {
    return Container(
      decoration: const BoxDecoration(color: Color(0xFFebebeb)),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFF0b4946),
              strokeWidth: 2,
            ),
            SizedBox(height: _rh(context, 16)),
            Text(
              'A carregar municípios...',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16 * _rw(context, 1),
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    if (_step == 0 || _step == 1) {
      if (_municipiosLoading) {
        return _buildMunicipiosLoading();
      }
      if (_step == 0) {
        return _MunicipiosStep(
          title: 'que municípios abaixo já costuma frequentar?',
          step: 1,
          selected: _frequenta,
          municipios: _municipiosList,
          onSelect: (m) => setState(() =>
              _frequenta.contains(m) ? _frequenta.remove(m) : _frequenta.add(m)),
          onNext: _nextStep,
        );
      }
      return _MunicipiosStep(
        title: 'que municípios visitaria para conhecer novos sitios?',
        step: 2,
        selected: _visitara,
        municipios: _municipiosList,
        onSelect: (m) => setState(() =>
            _visitara.contains(m) ? _visitara.remove(m) : _visitara.add(m)),
        onNext: _nextStep,
      );
    } else {
      return _FrequenciaStep(
        step: 3,
        frequencia: _frequencia,
        onSelect: (f) => setState(() => _frequencia = f),
        onFinish: () async {
          print('Selecionados etapa 1: ${_frequenta.toList()}');
          print('Selecionados etapa 2: ${_visitara.toList()}');
          print('Frequência: ${_frequencia?.apiValue}');
          if (mounted) await _nextStep();
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildVideoArea(),
          Expanded(
            child: _buildStepContent(),
          ),
        ],
      ),
    );
  }
}

class _MunicipiosStep extends StatelessWidget {
  final String title;
  final int step;
  final Set<String> selected;
  final List<String> municipios;
  final void Function(String) onSelect;
  final VoidCallback onNext;
  const _MunicipiosStep({
    required this.title,
    required this.step,
    required this.selected,
    required this.municipios,
    required this.onSelect,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFebebeb),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                _rw(context, 16), _rh(context, 16), _rw(context, 16), _rh(context, 80)),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$step',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 28 * rw,
                              fontFamily: 'Inter',
                              color: Colors.black)),
                      Text('/3',
                          style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 19 * rw,
                              fontFamily: 'Inter',
                              color: Colors.black)),
                      SizedBox(width: _rw(context, 12)),
                      Expanded(
                        child: Center(
                          child: Text(
                            title,
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontSize: 22 * rw,
                              fontWeight: FontWeight.w400,
                              fontFamily: 'Inter',
                              color: Colors.black,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: _rh(context, 24)),
                  Wrap(
                    alignment: WrapAlignment.start,
                    spacing: _rw(context, 12),
                    runSpacing: _rh(context, 18),
                    children: municipios.map((m) {
                      final bool isSelected = selected.contains(m);
                      return GestureDetector(
                        onTap: () => onSelect(m),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          padding: EdgeInsets.symmetric(
                              horizontal: _rw(context, 16),
                              vertical: _rh(context, 2)),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFFD600)
                                : Colors.white,
                            borderRadius:
                                BorderRadius.circular(_rw(context, 18)),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.25),
                                      offset: const Offset(0, 4),
                                      blurRadius: 4,
                                      spreadRadius: 0,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Text(
                            m,
                            style: TextStyle(
                              color:
                                  isSelected ? Colors.black : Colors.black87,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Inter',
                              fontSize: 12 * rw,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: _rh(context, 24)),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: const Color(0xFFebebeb),
              padding: EdgeInsets.fromLTRB(
                  _rw(context, 16), _rh(context, 8), _rw(context, 16), _rh(context, 24)),
              child: Center(
                child: SizedBox(
                  width: _rw(context, 242),
                  height: _rh(context, 48),
                  child: OutlinedButton(
                    onPressed: selected.isNotEmpty ? onNext : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black,
                      side: const BorderSide(color: Colors.black, width: 1),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(_rw(context, 16)),
                      ),
                      padding: EdgeInsets.zero,
                      backgroundColor: Colors.white,
                      textStyle: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 16 * rw,
                      ),
                    ),
                    child: const Text('próximo'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FrequenciaStep extends StatelessWidget {
  final int step;
  final FrequenciaUso? frequencia;
  final void Function(FrequenciaUso) onSelect;
  final VoidCallback onFinish;
  const _FrequenciaStep({
    required this.step,
    required this.frequencia,
    required this.onSelect,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    final opcoes = FrequenciaUso.values;
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFebebeb),
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                _rw(context, 16), _rh(context, 16), _rw(context, 16), _rh(context, 80)),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$step',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 32 * rw,
                              fontFamily: 'Inter',
                              color: Colors.black)),
                      Text('/3',
                          style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: 22 * rw,
                              fontFamily: 'Inter',
                              color: Colors.black)),
                      SizedBox(width: _rw(context, 12)),
                      Expanded(
                        child: Text(
                          'com que frequência usa os serviços da carris metropolitana?',
                          style: TextStyle(
                            fontSize: 22 * rw,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Inter',
                            color: Colors.black,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.left,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: _rh(context, 24)),
                  ...opcoes.map((op) => Padding(
                        padding: EdgeInsets.only(bottom: _rh(context, 4)),
                        child: Theme(
                          data: Theme.of(context).copyWith(
                            radioTheme: RadioThemeData(
                              fillColor: MaterialStateProperty.all(
                                  const Color(0xFF222222)),
                            ),
                          ),
                          child: RadioListTile<FrequenciaUso>(
                            value: op,
                            groupValue: frequencia,
                            onChanged: (val) {
                              if (val != null) onSelect(val);
                            },
                            activeColor: const Color(0xFFFFD600),
                            title: Text(
                              op.displayLabel,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w500,
                                fontSize: 18 * rw,
                                color: Colors.black,
                              ),
                              textAlign: TextAlign.left,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(_rw(context, 12)),
                            ),
                            tileColor: Colors.white,
                            selectedTileColor: const Color(0xFFFFF9E3),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 0, vertical: 0),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      )),
                  SizedBox(height: _rh(context, 24)),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: const Color(0xFFebebeb),
              padding: EdgeInsets.fromLTRB(
                  _rw(context, 16), _rh(context, 8), _rw(context, 16), _rh(context, 24)),
              child: Center(
                child: SizedBox(
                  width: _rw(context, 242),
                  height: _rh(context, 48),
                  child: ElevatedButton(
                    onPressed: frequencia != null ? onFinish : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: frequencia != null
                          ? const Color(0xFFFFD600)
                          : Colors.grey.shade400,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(_rw(context, 16)),
                      ),
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      textStyle: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 16 * rw,
                      ),
                    ),
                    child: const Text('concluir'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
