import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/colaborador/colaborador_indicacao_page.dart';
import 'package:carris_passageiro/home/main_navigation.dart';
import 'package:carris_passageiro/percurso_semanal/percurso_semanal_1_page.dart';
import 'package:carris_passageiro/percurso_semanal/percurso_semanal_3_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/vote_fav/vote_fav_welcome_page.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class ColaboradorWelcomePage extends StatefulWidget {
  const ColaboradorWelcomePage({Key? key}) : super(key: key);

  @override
  State<ColaboradorWelcomePage> createState() => _ColaboradorWelcomePageState();
}

class _ColaboradorWelcomePageState extends State<ColaboradorWelcomePage> {
  bool _isNavigating = false;
  int _tapCount = 0;
  DateTime? _lastTapTime;

  void _handleTap() async {
    final now = DateTime.now();
    if (_lastTapTime != null) {
      final difference = now.difference(_lastTapTime!);
      if (difference.inMilliseconds < 500) {
        _tapCount++;
        if (_tapCount >= 3 && !_isNavigating) {
          _isNavigating = true;
          final prefs = PreferencesService();
          await prefs.init();
          final contagem = await XpService(prefs).getContagemPorReferencia('onboarding');
          if (!context.mounted) return;
          final count = contagem ?? 0;
          Widget destination;
          if (count >= 3) {
            destination = MainNavigation(preferencesService: prefs);
          } else if (count == 2) {
            destination = VoteFavWelcomePage(preferencesService: prefs);
          } else if (count == 1) {
            destination = PercursoSemanal3Page(preferencesService: prefs);
          } else {
            destination = PercursoSemanal1Page(preferencesService: prefs);
          }
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        }
      } else {
        _tapCount = 1;
      }
    } else {
      _tapCount = 1;
    }
    _lastTapTime = now;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final rw = _rw(context, 1);
    final halfHeight = size.height * 0.5;
    final gradientTransitionHeight = _rh(context, 55);

    return GestureDetector(
      onTap: _handleTap,
      child: Scaffold(
        backgroundColor: const Color(0xFF003366),
        body: Column(
          children: [
            SizedBox(
              width: double.infinity,
              height: halfHeight,
              child: Stack(
                children: [
                  Image.asset(
                    'assets/images/foto_colaborador.png',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: halfHeight,
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: gradientTransitionHeight,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.fromARGB(0, 56, 124, 188),
                            Color.fromARGB(255, 27, 108, 184),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                color: const Color.fromARGB(255, 27, 108, 184),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: _rh(context, 20)),
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: 38 * rw,
                              color: Colors.white,
                              height: 1.2,
                            ),
                            children: const [
                              TextSpan(text: 'aqui a nossa\njornada '),
                              TextSpan(
                                text: 'começa',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: _rh(context, 25)),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: _rw(context, 320)),
                          child: Text(
                            'Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident.',
                            textAlign: TextAlign.left,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: 14 * rw,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(height: _rh(context, 40)),
                        Center(
                          child: SizedBox(
                            width: _rw(context, 265),
                            height: _rh(context, 52),
                            child: ElevatedButton(
                              onPressed: () {
                                TapFeedback.tap();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const ColaboradorIndicacaoPage(),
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
                                textStyle: TextStyle(
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16 * rw,
                                ),
                                elevation: 0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'iniciar',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13 * rw,
                                    ),
                                  ),
                                  SizedBox(width: _rw(context, 4)),
                                  Icon(Icons.chevron_right_rounded,
                                      size: _rw(context, 25)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: _rh(context, 60)),
                      ],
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
