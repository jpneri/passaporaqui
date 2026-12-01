import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/widgets/animated_notification_card.dart';
import '../home/pages/home_page.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class VoteFavXpPage extends StatelessWidget {
  final PreferencesService preferencesService;
  final List<Map<String, dynamic>> selecionados;

  const VoteFavXpPage({
    Key? key,
    required this.preferencesService,
    this.selecionados = const [],
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      body: NotificationCardOverlay(
        dismissTag: 'vote_fav_xp',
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
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: _rh(context, 60)),
                      Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 32)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ganhou ',
                                  style: TextStyle(
                                    fontSize: 33 * rw,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.black,
                                  ),
                                ),
                                Text(
                                  '50xp!',
                                  style: TextStyle(
                                    fontSize: 33 * rw,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: _rh(context, 10)),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 2,
                              children: [
                                Text(
                                  'Acumule experiência para\nsubir de nível e conquistar\nos melhores descontos!',
                                  style: TextStyle(
                                    fontSize: 14 * rw,
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.left,
                                ),
                                Transform.translate(
                                  offset: const Offset(0, -10),
                                  child: SvgPicture.asset(
                                    'assets/icons/papel_canta.svg',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: _rh(context, 34)),
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        Image.asset(
                          'assets/images/semana3.png',
                          fit: BoxFit.contain,
                        ),
                      ],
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
                height: _rh(context, 48),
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
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (context) => HomePage(
                          preferencesService: preferencesService,
                        ),
                      ),
                      (route) => false,
                    );
                  },
                  child: Text(
                    'gostei!',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14 * rw,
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
