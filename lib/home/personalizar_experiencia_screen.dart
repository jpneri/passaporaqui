import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/home/personalizar_etapas_screen.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/colaborador/colaborador_welcome_page.dart';

class PersonalizarExperienciaScreen extends StatefulWidget {
  final VoidCallback? onNext;
  final VoidCallback? onSkip;
  final double gradientAngle; // em graus
  final PreferencesService preferencesService;
  const PersonalizarExperienciaScreen({
    Key? key,
    this.onNext,
    this.onSkip,
    this.gradientAngle = 30,
    required this.preferencesService,
  }) : super(key: key);

  @override
  State<PersonalizarExperienciaScreen> createState() =>
      _PersonalizarExperienciaScreenState();
}

class _PersonalizarExperienciaScreenState
    extends State<PersonalizarExperienciaScreen> {
  double? _imageAspectRatio;

  @override
  void initState() {
    super.initState();
    _loadImageDimensions();
  }

  Future<void> _loadImageDimensions() async {
    try {
      final data = await rootBundle.load('assets/images/grupo-1.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      if (mounted && frame.image.width > 0) {
        setState(() {
          _imageAspectRatio = frame.image.height / frame.image.width;
        });
      }
    } catch (_) {}
  }

  static double _rw(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.width / 390);
  }

  static double _rh(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.height / 844);
  }

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    final double angleRad = widget.gradientAngle * (math.pi / 180);
    final Alignment gradientBegin = Alignment(
      math.cos(angleRad - math.pi),
      math.sin(angleRad - math.pi),
    );
    final Alignment gradientEnd = Alignment(
      math.cos(angleRad),
      math.sin(angleRad),
    );
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: gradientBegin,
            end: gradientEnd,
            colors: const [Color(0xFFebe4de), Color(0xFFe0d7ce)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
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
                              text: 'personalize\na ',
                              style: TextStyle(fontWeight: FontWeight.w500)),
                          TextSpan(
                              text: 'experiência',
                              style: TextStyle(fontWeight: FontWeight.w900)),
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
                    SizedBox(height: _rh(context, 24)),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final w = constraints.maxWidth;
                        final ratio = _imageAspectRatio ?? (3 / 4);
                        final h = w * ratio;
                        return SizedBox(
                          width: w,
                          height: h,
                          child: Image.asset(
                            'assets/images/grupo-1.png',
                            fit: BoxFit.contain,
                            alignment: Alignment.topCenter,
                          ),
                        );
                      },
                    ),
                    SizedBox(height: _rh(context, 12)),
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
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PersonalizarEtapasScreen(
                                  preferencesService: widget.preferencesService,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD600),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(_rw(context, 16)),
                            ),
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'próximo',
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
                          onPressed: widget.onSkip ??
                              () async {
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
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MainNavigation(
                                        preferencesService:
                                            widget.preferencesService,
                                      ),
                                    ),
                                  );
                                } else {
                                  await widget.preferencesService
                                      .setLastOnboardingStatus('pulado');
                                  await widget.preferencesService
                                      .setFluxoInicialFinalizado(true);
                                  await onboardingService.patchStatus(
                                    onboardingStep: 0,
                                    onboardingStatus: 'Pulado',
                                  );
                                  if (!mounted) return;
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const ColaboradorWelcomePage(),
                                    ),
                                  );
                                }
                              },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color.fromARGB(255, 255, 255, 255),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(_rw(context, 16)),
                            ),
                            elevation: 0,
                            padding: EdgeInsets.zero,
                          ),
                          child: Text(
                            'agora não',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14 * rw,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: _rh(context, 1)),
                    Center(
                      child: TextButton(
                        onPressed: () {},
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 0.1),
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
    );
  }
}
