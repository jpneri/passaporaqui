import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/navigation/post_login_navigation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:app_settings/app_settings.dart';

class PersonalizarLocalizacaoScreen extends StatefulWidget {
  final PreferencesService preferencesService;
  final VoidCallback? onNext;
  const PersonalizarLocalizacaoScreen({
    Key? key,
    required this.preferencesService,
    this.onNext,
  }) : super(key: key);

  @override
  State<PersonalizarLocalizacaoScreen> createState() =>
      _PersonalizarLocalizacaoScreenState();
}

class _PersonalizarLocalizacaoScreenState
    extends State<PersonalizarLocalizacaoScreen> with WidgetsBindingObserver {
  bool _mostrarConteudo = false;

  /// true quando o usuário tocou em "Ajustes" — ao voltar (resumed), verificamos se permitiu. Só passa a false quando concluímos "negada".
  bool _foiParaAjustes = false;

  /// evita correr várias verificações em paralelo ao receber vários resumed
  bool _verificandoAposAjustes = false;

  /// true enquanto aguarda confirmação/navegação após aceitar localização
  bool _mostrarLoading = false;

  static void _log(String msg) => debugPrint('[LOCALIZAÇÃO] $msg');

  @override
  void initState() {
    super.initState();
    _log('initState — tela de permissão de localização aberta');
    WidgetsBinding.instance.addObserver(this);
    _verificarFluxoFinalizado();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _log('verificando permissão ao carregar a tela...');
      _verificarEPularSePermitido();
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        if (!_mostrarConteudo) {
          _log('fallback 800ms: mostrando tela (Ajustes / Agora não)');
          setState(() => _mostrarConteudo = true);
        }
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _log('dispose — saindo da tela de localização');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _log(
          'app resumed (voltou ao primeiro plano) | _foiParaAjustes=$_foiParaAjustes | _verificando=$_verificandoAposAjustes');
      // Sempre que voltar ao app, verificar se a permissão foi concedida (diálogo do sistema ou Ajustes)
      _verificarPermissaoAposResume();
    }
  }

  /// Ao voltar ao app (resumed), verifica se a permissão foi concedida e avança para a próxima tela.
  Future<void> _verificarPermissaoAposResume() async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    final ok = await _estaPermissaoConcedida();
    _log('_verificarPermissaoAposResume: permissão = ${ok ? "CONCEDIDA" : "negada"}');
    if (!mounted) return;
    if (ok) {
      _log('→ permissão concedida ao voltar. Indo para a próxima tela.');
      _irParaProxima();
      return;
    }
    if (_foiParaAjustes && !_verificandoAposAjustes) {
      _log('→ verificando se permitiu localização (veio dos Ajustes)');
      _verificarAoVoltarDaConfig();
    }
  }

  /// Chamado quando o usuário foi para a tela de config e voltou. Se permitiu → segue o fluxo; se não → fica na tela.
  /// _foiParaAjustes só passa a false quando concluímos "negada", para que um novo resumed volte a tentar.
  Future<void> _verificarAoVoltarDaConfig() async {
    _verificandoAposAjustes = true;
    const atrasos = [
      Duration(milliseconds: 800),
      Duration(milliseconds: 2000),
      Duration(milliseconds: 3500),
    ];
    for (var i = 0; i < atrasos.length; i++) {
      _log(
          '_verificarAoVoltarDaConfig: tentativa ${i + 1}/${atrasos.length} — aguardando ${atrasos[i].inMilliseconds}ms...');
      await Future.delayed(atrasos[i]);
      if (!mounted) break;
      final ok = await _estaPermissaoConcedidaViaRequest();
      _log(
          '_verificarAoVoltarDaConfig: tentativa ${i + 1} = ${ok ? "CONCEDIDA" : "negada"}');
      if (!mounted) break;
      if (ok) {
        _log('→ usuário permitiu nos Ajustes. Seguindo fluxo.');
        _verificandoAposAjustes = false;
        if (mounted) _irParaProxima();
        return;
      }
    }
    if (mounted) setState(() => _foiParaAjustes = false);
    _verificandoAposAjustes = false;
    _log(
        '→ concluído: não permitiu (ou plugin ainda em cache). _foiParaAjustes=false. Próximo resumed não verifica.');
  }

  /// Usa .request() para forçar o plugin a reconsultar o sistema. Regista o status real no console.
  Future<bool> _estaPermissaoConcedidaViaRequest() async {
    try {
      final s1 = await Permission.locationWhenInUse.request().timeout(
          const Duration(seconds: 4),
          onTimeout: () => PermissionStatus.denied);
      _log('  request() locationWhenInUse = $s1');
      if (s1.isGranted) return true;
      final s2 = await Permission.location.request().timeout(
          const Duration(seconds: 4),
          onTimeout: () => PermissionStatus.denied);
      _log('  request() location = $s2');
      return s2.isGranted;
    } catch (e) {
      _log('  _estaPermissaoConcedidaViaRequest erro: $e');
      return false;
    }
  }

  void _irParaProxima() {
    _log('_irParaProxima: navegando para a próxima tela');
    if (mounted) setState(() => _mostrarLoading = true);
    void navegar() {
      if (!mounted) return;
      _log('_goToNext: executando navegação');
      _goToNext(context);
    }

    // Tentar no próximo frame (diálogo já fechou).
    WidgetsBinding.instance.addPostFrameCallback((_) => navegar());
    // Fallback: em alguns dispositivos o próximo frame pode demorar; garantir navegação.
    Future.delayed(const Duration(milliseconds: 500), navegar);
  }

  Future<bool> _estaPermissaoConcedida() async {
    try {
      final s1 = await Permission.locationWhenInUse.status.timeout(
          const Duration(seconds: 2),
          onTimeout: () => PermissionStatus.denied);
      if (s1.isGranted) return true;
      final s2 = await Permission.location.status.timeout(
          const Duration(seconds: 2),
          onTimeout: () => PermissionStatus.denied);
      return s2.isGranted;
    } catch (_) {
      return false;
    }
  }

  /// Pede a permissão de localização (abre o diálogo do sistema). Se concedida, avança.
  Future<void> _requestLocationPermission() async {
    _log('pedindo permissão de localização...');
    try {
      var status = await Permission.locationWhenInUse.request().timeout(
          const Duration(seconds: 10),
          onTimeout: () => PermissionStatus.denied);
      _log('locationWhenInUse.request() = $status');
      if (!mounted) return;
      if (status.isGranted) {
        _log('→ permissão concedida. Indo para a próxima tela.');
        await _confirmarEPassar();
        return;
      }
      status = await Permission.location.request().timeout(
          const Duration(seconds: 10),
          onTimeout: () => PermissionStatus.denied);
      _log('location.request() = $status');
      if (!mounted) return;
      if (status.isGranted) {
        _log('→ permissão concedida. Indo para a próxima tela.');
        await _confirmarEPassar();
      }
    } catch (e) {
      _log('_requestLocationPermission erro: $e');
    }
  }

  /// Pequeno delay e re-verificação para garantir que o sistema atualizou antes de navegar.
  Future<void> _confirmarEPassar() async {
    if (mounted) setState(() => _mostrarLoading = true);
    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    final ok = await _estaPermissaoConcedida();
    if (!mounted) return;
    if (ok) {
      _irParaProxima();
    } else {
      setState(() => _mostrarLoading = false);
    }
  }

  /// Se a localização já estiver permitida, pula para a próxima tela.
  /// Caso contrário, mostra a tela e pede a permissão logo (diálogo do sistema).
  Future<void> _verificarEPularSePermitido() async {
    final ok = await _estaPermissaoConcedida();
    _log(
        '_verificarEPularSePermitido: permissão ao carregar = ${ok ? "CONCEDIDA" : "negada"}');
    if (!mounted) return;
    if (ok) {
      _log('→ já tinha permissão. Indo para a próxima tela.');
      _irParaProxima();
      return;
    }
    if (!mounted) return;
    if (!_mostrarConteudo) {
      _log('→ mostrando tela e pedindo permissão ao abrir');
      setState(() => _mostrarConteudo = true);
      _requestLocationPermission();
    }
  }

  Future<void> _verificarFluxoFinalizado() async {
    final fluxoFinalizado =
        await widget.preferencesService.getFluxoInicialFinalizado();
    _log('_verificarFluxoFinalizado: fluxoInicialFinalizado=$fluxoFinalizado');
    if (fluxoFinalizado && mounted) {
      _log('→ redirecionando para MainNavigation');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainNavigation(
            preferencesService: widget.preferencesService,
          ),
        ),
      );
    }
  }

  void _goToNext(BuildContext context) {
    _log(
        '_goToNext: onNext=${widget.onNext != null ? "callback" : "null"}');
    if (widget.onNext != null) {
      widget.onNext!();
      return;
    }
    _resolveAndNavigateToPostLogin(context);
  }

  /// Resolve o destino pela API (GET /onboarding/dados) e navega.
  /// Usado após conceder localização quando a tela foi aberta sem onNext (fluxo pós-login).
  Future<void> _resolveAndNavigateToPostLogin(BuildContext context) async {
    final onboardingService = OnboardingService(widget.preferencesService);
    final dest = await onboardingService.resolvePostLoginDestination();
    if (!context.mounted) return;
    navigateToPostLoginDestination(context, dest, widget.preferencesService);
  }

  static double _rw(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.width / 390);
  }

  static double _rh(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.height / 844);
  }

  @override
  Widget build(BuildContext context) {
    if (!_mostrarConteudo) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: SizedBox.shrink()),
      );
    }
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.top -
                      MediaQuery.of(context).padding.bottom,
                ),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: _rh(context, 32)),
                            RichText(
                              text: TextSpan(
                                style: TextStyle(
                                    fontSize: 32 * rw,
                                    color: Colors.black,
                                    height: 1.1),
                                children: const [
                                  TextSpan(
                                      text: 'ative a\n',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w500)),
                                  TextSpan(
                                      text: 'localização',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900)),
                                ],
                              ),
                            ),
                            SizedBox(height: _rh(context, 18)),
                            Text(
                              'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident.',
                              style: TextStyle(
                                fontSize: 13.5 * rw,
                                color: const Color(0xFF1F252C),
                                fontWeight: FontWeight.w400,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: SizedBox(
                                width: _rw(context, 242),
                                height: _rh(context, 48),
                                child: ElevatedButton(
                                  onPressed: () async {
                                    TapFeedback.tap();
                                    _log(
                                        'utilizador tocou em "Ajustes" → _foiParaAjustes=true');
                                    setState(() => _foiParaAjustes = true);
                                    bool abriu = false;
                                    try {
                                      await AppSettings.openAppSettings(
                                        type: AppSettingsType.location,
                                        asAnotherTask: true,
                                      );
                                      abriu = true;
                                    } catch (_) {}
                                    if (!abriu) {
                                      try {
                                        await openAppSettings();
                                        abriu = true;
                                      } catch (_) {}
                                    }
                                    if (!mounted) return;
                                    if (!abriu) {
                                      _log(
                                          'não foi possível abrir as definições → _foiParaAjustes=false');
                                      setState(() => _foiParaAjustes = false);
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Não foi possível abrir as configurações do app.'),
                                        ),
                                      );
                                    } else {
                                      _log(
                                          'definições abertas. Ao voltar ao app será verificada a permissão.');
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFD600),
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          _rw(context, 16)),
                                    ),
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'ajustes',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14 * rw,
                                        ),
                                      ),
                                      SizedBox(width: _rw(context, 10)),
                                      Icon(Icons.arrow_forward_ios_rounded,
                                          color: Colors.black,
                                          size: _rw(context, 20)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: _rh(context, 16)),
                            Center(
                              child: SizedBox(
                                width: _rw(context, 242),
                                height: _rh(context, 48),
                                child: ElevatedButton(
                                  onPressed: () {
                                    _log(
                                        'utilizador tocou em "Agora não" → seguindo fluxo sem permissão');
                                    if (widget.onNext != null) {
                                      widget.onNext!();
                                    } else {
                                      _goToNext(context);
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE0E0E0),
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          _rw(context, 16)),
                                    ),
                                    elevation: 0,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: Text(
                                    'Agora não',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14 * rw,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: _rh(context, 18)),
                            Center(
                              child: TextButton(
                                onPressed: () {},
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 0.1),
                                      child: Text(
                                        'Política de Privacidade',
                                        style: TextStyle(
                                          color: const Color(0xFF1F252C),
                                          decoration: TextDecoration.none,
                                          fontSize: 14 * rw,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 1,
                                      left: 0,
                                      right: 0,
                                      child: Container(
                                        height: 1.15,
                                        color: const Color(0xFF1F252C),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: _rh(context, 30)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: _rw(context, 255),
                        height: _rh(context, 280),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                              color: const Color(0xFFFFD600),
                              width: _rw(context, 3)),
                          borderRadius: BorderRadius.circular(_rw(context, 18)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: _rw(context, 12)),
                      Padding(
                        padding: EdgeInsets.only(
                            top: _rh(context, 180), left: _rw(context, 6)),
                        child: Icon(
                          Icons.arrow_back,
                          size: _rw(context, 40),
                          color: const Color.fromARGB(255, 0, 0, 0),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: _rw(context, 55),
              top: _rh(context, 260),
              bottom: 0,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: _rh(context, 80)),
                    child: Text(
                      'Permitir Durante o Uso do App',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12 * rw,
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_mostrarLoading)
              Positioned.fill(
                child: Container(
                  color: Colors.white.withOpacity(0.85),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFFD600),
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
