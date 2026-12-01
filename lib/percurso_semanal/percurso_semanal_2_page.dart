import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/xp_referencia_tipo.dart';
import 'package:carris_passageiro/api/xp_service.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import 'percurso_semanal_3_page.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class PercursoSemanal2Page extends StatefulWidget {
  final PreferencesService preferencesService;

  const PercursoSemanal2Page({
    Key? key,
    required this.preferencesService,
  }) : super(key: key);

  @override
  State<PercursoSemanal2Page> createState() => _PercursoSemanal2PageState();
}

class _PercursoSemanal2PageState extends State<PercursoSemanal2Page> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await XpService(widget.preferencesService).adicionar(
        pontos: 50,
        referenciaTipoId: XpReferenciaTipo.loginSemanal,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      body: NotificationCardOverlay(
        dismissTag: 'percurso_semanal_2',
        text: 'Concluiu uma tarefa da semana!',
        isGreen: true,
        margin: EdgeInsets.symmetric(
            horizontal: _rw(context, 25),
            vertical: _rh(context, 50)),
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
                      padding: EdgeInsets.only(
                          left: _rw(context, 60),
                          right: _rw(context, 40)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Image.asset(
                            'assets/icons/casa.png',
                            width: _rw(context, 50),
                            height: _rh(context, 50),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ganhou ',
                                style: TextStyle(
                                  fontSize: 36 * rw,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                '50xp!',
                                style: TextStyle(
                                  fontSize: 36 * rw,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: _rh(context, 8)),
                          Text(
                            'Acumule experiência para\nsubir de nível e conquistar\nos melhores descontos!',
                            style: TextStyle(
                              fontSize: 16 * rw,
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.start,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: _rh(context, 70)),
                    Padding(
                      padding: EdgeInsets.only(right: _rw(context, 70)),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.centerLeft,
                        children: [
                          Image.asset(
                            'assets/images/semana2.png',
                            fit: BoxFit.contain,
                            width: MediaQuery.of(context).size.width * 0.85,
                          ),
                          Positioned(
                            bottom: _rh(context, 110),
                            right: _rw(context, -60),
                            child: Image.asset(
                              'assets/icons/tooltip_1.png',
                              width: _rw(context, 180),
                              height: _rh(context, 180),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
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
                height: _rh(context, 52),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD600),
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_rw(context, 12)),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () {
                    TapFeedback.tap();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PercursoSemanal3Page(
                          preferencesService: widget.preferencesService,
                        ),
                      ),
                    );
                  },
                  child: Text(
                    'gostei!',
                    style: TextStyle(
                      fontFamily: 'Inter',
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
