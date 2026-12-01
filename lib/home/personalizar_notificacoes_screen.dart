import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:app_settings/app_settings.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/navigation/post_login_navigation.dart';

class PersonalizarNotificacoesScreen extends StatefulWidget {
  final PreferencesService preferencesService;
  final VoidCallback? onNext;
  const PersonalizarNotificacoesScreen({
    Key? key,
    required this.preferencesService,
    this.onNext,
  }) : super(key: key);

  @override
  State<PersonalizarNotificacoesScreen> createState() =>
      _PersonalizarNotificacoesScreenState();
}

class _PersonalizarNotificacoesScreenState
    extends State<PersonalizarNotificacoesScreen> with WidgetsBindingObserver {
  /// false até confirmar que as notificações não estão permitidas (evita flash da tela).
  bool _mostrarConteudo = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _verificarFluxoFinalizado();
    _logFluxoFinalizado();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verificarEPularSePermitido();
      // Garantir que a tela apareça mesmo se a verificação travar (ex.: Samsung)
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        if (!_mostrarConteudo) setState(() => _mostrarConteudo = true);
      });
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verificarEPularSePermitido();
    }
  }

  /// Se as notificações já estiverem permitidas, pula para a próxima tela.
  /// Caso contrário, mostra a tela e pede a permissão logo (diálogo do sistema).
  /// Em dispositivos onde a verificação falha ou demora (ex.: alguns Samsung), garantimos que a tela seja exibida.
  Future<void> _verificarEPularSePermitido() async {
    try {
      final status = await Permission.notification.status.timeout(
          const Duration(seconds: 2),
          onTimeout: () => PermissionStatus.denied);
      if (!mounted) return;
      if (status.isGranted) {
        _goToNext(context);
        return;
      }
    } catch (_) {
      // Em alguns dispositivos (ex. Samsung) a API pode falhar; mostramos a tela na mesma.
      if (!mounted) return;
    }
    if (!mounted) return;
    if (!_mostrarConteudo) {
      setState(() => _mostrarConteudo = true);
      // Pedir permissão logo ao abrir a tela; se o utilizador permitir, avança automaticamente.
      _requestNotificationPermission();
    }
  }

  Future<void> _verificarFluxoFinalizado() async {
    final fluxoFinalizado =
        await widget.preferencesService.getFluxoInicialFinalizado();
    if (fluxoFinalizado && mounted) {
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

  Future<void> _logFluxoFinalizado() async {
    final valor = await widget.preferencesService.getFluxoInicialFinalizado();
    print('[DEBUG] Valor de fluxo_inicial_finalizado ao abrir notificações: ' +
        valor.toString());
  }

  Future<void> _requestNotificationPermission() async {
    print('[DEBUG] Solicitando permissão de notificação...');
    final status = await Permission.notification.request();
    print('[DEBUG] Status da permissão de notificação: ' + status.toString());
    if (!mounted) return;
    if (status.isGranted) {
      print(
          '[DEBUG] Permissão de notificação concedida, indo para próxima etapa.');
      Future.delayed(const Duration(milliseconds: 400), () {
        if (!mounted) return;
        _goToNext(context);
      });
    }
  }

  void _goToNext(BuildContext context) {
    // Marca que a tela de notificações já foi mostrada/visitada (garante ordem notificações → localização no primeiro login).
    widget.preferencesService.setNotificacoesTelaJaMostrada(true);
    if (widget.onNext != null) {
      widget.onNext!();
      return;
    }
    _resolveAndNavigateToPostLogin(context);
  }

  /// Resolve o destino pela API (GET /onboarding/dados) e navega.
  /// Usado após conceder notificações quando a tela foi aberta sem onNext (fluxo pós-login).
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
                                      text: 'ative as\n',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w500)),
                                  TextSpan(
                                      text: 'notificações',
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
                                width: 242,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: () async {
                                    TapFeedback.tap();
                                    bool abriu = false;
                                    try {
                                      await AppSettings.openAppSettings(
                                        type: AppSettingsType.notification,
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
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Não foi possível abrir as configurações do app.'),
                                        ),
                                      );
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
                                width: 242,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: () {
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: _rw(context, 280),
                        height: _rh(context, 220),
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
                      SizedBox(height: _rh(context, 12)),
                      SizedBox(
                        width: _rw(context, 200),
                        height: _rh(context, 44),
                        child: Stack(
                          children: [
                            Align(
                              alignment: Alignment.center,
                              child: Padding(
                                padding: EdgeInsets.only(
                                    top: 0, left: _rw(context, 130)),
                                child: Icon(
                                  Icons.arrow_upward,
                                  size: _rw(context, 40),
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: _rw(context, 120),
              right: 0,
              top: _rh(context, 175),
              bottom: 0,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: _rh(context, 60)),
                    child: Text(
                      'Permitir',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17 * rw,
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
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

/// Desenha uma seta arredondada apontando para cima (para o botão "permitir").
class _RoundedArrowUpPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    // Ponta no topo; base mais larga embaixo com cantos arredondados
    const r = 6.0;
    final baseY = h - r;
    final left = w * 0.2;
    final right = w * 0.8;
    path.moveTo(w / 2, 4);
    path.lineTo(right, baseY - 8);
    path.quadraticBezierTo(right, baseY, right - r, baseY);
    path.lineTo(left + r, baseY);
    path.quadraticBezierTo(left, baseY, left, baseY - 8);
    path.close();
    final fill = Paint()
      ..color = const Color(0xFFFFD600)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fill);
    final stroke = Paint()
      ..color = const Color(0xFFFFD600)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
