import 'package:flutter/material.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import 'percurso_semanal_2_page.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class PercursoSemanal1Page extends StatelessWidget {
  final PreferencesService preferencesService;

  const PercursoSemanal1Page({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F3),
      body: NotificationCardOverlay(
        dismissTag: 'percurso_semanal_1',
        text: 'Novo recurso desbloqueado!',
        isGreen: false,
        margin: EdgeInsets.symmetric(
            horizontal: _rw(context, 24),
            vertical: _rh(context, 24)),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                      padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                      child: SizedBox(
                        width: double.infinity,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.centerLeft,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'desbloqueou o ',
                                  style: TextStyle(
                                    fontSize: 37 * rw,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(height: _rh(context, 10)),
                                Transform.translate(
                                  offset: Offset(0, _rh(context, -24)),
                                  child: Text(
                                    'percurso semanal',
                                    style: TextStyle(
                                      fontSize: 35 * rw,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Positioned(
                              top: _rh(context, -10),
                              right: _rw(context, 25),
                              child: Image.asset(
                                'assets/icons/cadeado.png',
                                width: _rw(context, 66),
                                height: _rh(context, 66),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, _rh(context, -17)),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Acumule experiência para\nsubir de nível e conquistar\nos melhores descontos!',
                            style: TextStyle(
                              fontSize: 16 * rw,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.left,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: _rh(context, 16)),
                    Center(
                      child: Image.asset(
                        'assets/images/semana1.png',
                        fit: BoxFit.contain,
                        width: MediaQuery.of(context).size.width * 0.85,
                      ),
                    ),
                    SizedBox(height: _rh(context, 24)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                bottom: _rh(context, 32),
                left: _rw(context, 90),
                right: _rw(context, 90),
                top: _rh(context, 8),
              ),
              child: SizedBox(
                width: double.infinity,
                height: _rh(context, 46),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFDD00),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_rw(context, 12)),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    TapFeedback.tap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PercursoSemanal2Page(
                          preferencesService: preferencesService,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    'gostei!',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13 * rw,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}
