import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/colaborador/colaborador_welcome_page.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';

class TituloDesbloqueadoScreen extends StatefulWidget {
  final PreferencesService preferencesService;
  const TituloDesbloqueadoScreen({Key? key, required this.preferencesService})
      : super(key: key);

  @override
  State<TituloDesbloqueadoScreen> createState() =>
      _TituloDesbloqueadoScreenState();
}

class _TituloDesbloqueadoScreenState extends State<TituloDesbloqueadoScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  bool _showGif = true;

  /// Dispositivos com tela pequena ou pouca altura: não carregar o GIF (economia de memória).
  static bool _isLowEndDevice(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.shortestSide < 400 || size.height < 700;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.forward();
      if (!mounted) return;
      if (_isLowEndDevice(context)) {
        setState(() => _showGif = false);
        return;
      }
      precacheImage(
        const AssetImage('assets/images/animacao.gif'),
        context,
      ).catchError((_) {});
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showGif = false);
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Escala baseada na largura de referência (ex.: 390)
  static double _rw(BuildContext context, double value) {
    final w = MediaQuery.of(context).size.width;
    return value * (w / 390);
  }

  /// Escala baseada na altura de referência (ex.: 844)
  static double _rh(BuildContext context, double value) {
    final h = MediaQuery.of(context).size.height;
    return value * (h / 844);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> titulos = [
      'Sabe o que quer',
      'Degustador Iniciante',
      'Gourmet Aventureiro',
      'Caçador de Recompensas',
    ];
    final rw = _rw(context, 1);
    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFB6C6C6),
                  Color.fromARGB(197, 11, 73, 70),
                ],
              ),
            ),
            child: NotificationCardOverlay(
              dismissTag: 'titulo_desbloqueado',
              text: 'Novo recurso desbloqueado!',
              isGreen: false,
              margin: EdgeInsets.symmetric(horizontal: _rw(context, 16)),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: _rh(context, 32)),
                    Expanded(
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(height: _rh(context, 130)),
                          // Título principal: SVG por cima do texto (esquerda), sem empurrar o texto
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: _rw(context, 16)),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                RichText(
                                  textAlign: TextAlign.center,
                                  text: TextSpan(
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 32 * rw,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                    children: [
                                      const TextSpan(text: 'desbloqueou um\n'),
                                      TextSpan(
                                        text: 'novo título!',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 30 * rw,
                                            color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  right: _rw(context, 90),
                                  bottom: _rh(context, 65),
                                  child: SvgPicture.asset(
                                    'assets/icons/sabe_oq_quer.svg',
                                    width: _rw(context, 200),
                                    height: _rh(context, 65),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                Positioned(
                                  right: _rw(context, -26),
                                  bottom: _rh(context, -10),
                                  child: SvgPicture.asset(
                                    'assets/icons/cadeado.svg',
                                    width: _rw(context, 65),
                                    height: _rh(context, 65),
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Placeholder para animação/ilustração
                          SizedBox(height: _rh(context, 50)),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: _rw(context, 70)),
                            child: Text(
                              'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore!',
                              textAlign: TextAlign.left,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14 * rw,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 18)),
                          // Lista de títulos animada
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: _rw(context, 50)),
                            child: SlideTransition(
                              position: _slideAnimation,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0),
                                      borderRadius: BorderRadius.circular(_rw(context, 10)),
                                      border: Border.all(color: Colors.white, width: 1),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        ...[0, 1, 2, 3].map((i) {
                                          final bool isFirst = i == 0;
                                          final bool isSecondLast = i == 3;
                                          final bool isLast = i == 3;

                                          Widget item = Container(
                                            margin: EdgeInsets.symmetric(
                                                vertical: 1, horizontal: _rw(context, 13)),
                                            decoration: BoxDecoration(
                                              color: isFirst ? Colors.white : Colors.transparent,
                                              borderRadius: BorderRadius.circular(_rw(context, 10)),
                                              border: isFirst
                                                  ? null
                                                  : Border.all(
                                                      color: Colors.white,
                                                      width: 1.2,
                                                    ),
                                              boxShadow: [
                                                if (isFirst || isLast)
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.10),
                                                    blurRadius: 7,
                                                    offset: const Offset(0, 1),
                                                  ),
                                              ],
                                            ),
                                            padding: EdgeInsets.zero,
                                            child: SizedBox(
                                              height: _rh(context, 40),
                                              child: Row(
                                                children: [
                                                  SizedBox(width: _rw(context, 18)),
                                                  Expanded(
                                                    child: Align(
                                                      alignment: Alignment.centerLeft,
                                                      child: Text(
                                                        titulos[i],
                                                        style: TextStyle(
                                                          fontFamily: 'Inter',
                                                          fontWeight: FontWeight.w500,
                                                          fontSize: 12 * rw,
                                                          color: isFirst ? Colors.black : Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  isFirst
                                                      ? SvgPicture.asset(
                                                          'assets/icons/cadeado_aberto.svg',
                                                          width: _rw(context, 16),
                                                          height: _rh(context, 16),
                                                        )
                                                      : SvgPicture.asset(
                                                          'assets/icons/cadeado_fechado.svg',
                                                          width: _rw(context, 16),
                                                          height: _rh(context, 16),
                                                        ),
                                                  SizedBox(width: _rw(context, 18)),
                                                ],
                                              ),
                                            ),
                                          );

                                          if (isFirst) {
                                            return Padding(
                                              padding: EdgeInsets.only(top: _rh(context, 13)),
                                              child: item,
                                            );
                                          } else if (isSecondLast || isLast) {
                                            return Padding(
                                              padding: EdgeInsets.only(bottom: _rh(context, 13)),
                                              child: item,
                                            );
                                          } else {
                                            return item;
                                          }
                                        }),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    left: _rw(context, -18),
                                    bottom: _rh(context, -18),
                                    child: SvgPicture.asset(
                                      'assets/icons/icone_cadeado.svg',
                                      width: _rw(context, 42),
                                      height: _rh(context, 42),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 24)),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: _rw(context, 75), vertical: _rh(context, 24)),
                    child: SizedBox(
                      width: double.infinity,
                      height: _rh(context, 48),
                      child: ElevatedButton(
                        onPressed: () async {
                          TapFeedback.tap();
                          final onboardingService =
                              OnboardingService(widget.preferencesService);
                          final result = await onboardingService.getDados();
                          if (!mounted) return;
                          if (result.success &&
                              result.dados != null &&
                              result.dados!.hasCompletedIndicationFlow) {
                            await onboardingService.syncToLocal(result.dados!);
                            await widget.preferencesService
                                .setFluxoInicialFinalizado(true);
                            if (!mounted) return;
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MainNavigation(
                                  preferencesService:
                                      widget.preferencesService,
                                ),
                              ),
                              (route) => false,
                            );
                          } else {
                            await widget.preferencesService
                                .setFluxoInicialFinalizado(true);
                            if (!mounted) return;
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ColaboradorWelcomePage(),
                              ),
                              (route) => false,
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD600),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(_rw(context, 16)),
                          ),
                          elevation: 0,
                          textStyle: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            fontSize: 13 * rw,
                          ),
                        ),
                        child: const Text('gostei!'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_showGif)
          Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Fundo sempre visível (dispositivos fracos ou GIF a falhar)
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFB6C6C6),
                          Color.fromARGB(197, 11, 73, 70),
                        ],
                      ),
                    ),
                  ),
                  // GIF do alce (quando carregar aparece por cima)
                  Image.asset(
                    'assets/images/animacao.gif',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    frameBuilder: (_, child, frame, loaded) {
                      if (!loaded && frame == null) {
                        return const SizedBox.shrink();
                      }
                      return child;
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
