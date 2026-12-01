import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/estabelecimentos_service.dart';
import 'package:carris_passageiro/vote_fav/vote_fav_votar_page.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';

double _rw(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.width / 390);
double _rh(BuildContext context, double value) =>
    value * (MediaQuery.of(context).size.height / 844);

class VoteFavWelcomePage extends StatefulWidget {
  final PreferencesService preferencesService;
  const VoteFavWelcomePage({Key? key, required this.preferencesService})
      : super(key: key);

  @override
  State<VoteFavWelcomePage> createState() => _VoteFavWelcomePageState();
}

class _VoteFavWelcomePageState extends State<VoteFavWelcomePage> {
  bool _loading = false;

  static void _debugLogGrupos(List<List<Map<String, dynamic>>> grupos) {
    debugPrint('═══════════════════════════════════════════════════');
    debugPrint('[VoteFav] SUGESTÕES - ${grupos.length} grupos');
    debugPrint('═══════════════════════════════════════════════════');
    for (var i = 0; i < grupos.length; i++) {
      debugPrint('');
      debugPrint('┌── GRUPO ${i + 1} (${grupos[i].length} registos) ─────────────────────');
      for (var j = 0; j < grupos[i].length; j++) {
        final r = grupos[i][j];
        debugPrint('│');
        debugPrint('│  Registro ${j + 1}:');
        r.forEach((key, value) {
          debugPrint('│    • $key: $value');
        });
        final municipio = r['municipio'] ?? r['município'] ?? r['nome_municipio'];
        if (municipio != null) {
          debugPrint('│    → MUNICÍPIO: $municipio');
        } else {
          debugPrint('│    → MUNICÍPIO: (não informado na resposta)');
        }
      }
      debugPrint('└──────────────────────────────────────────────');
    }
    debugPrint('═══════════════════════════════════════════════════');
  }

  Future<void> _iniciar() async {
    if (_loading) return;
    setState(() => _loading = true);
    TapFeedback.tap();

    final service = EstabelecimentosService(widget.preferencesService);
    final grupos = await service.sugestoes();

    if (!mounted) return;
    setState(() => _loading = false);

    if (grupos.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Configure os municípios de interesse nas suas preferências para ver sugestões na sua zona.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    if (kDebugMode) {
      _debugLogGrupos(grupos);
    }

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VoteFavVotarPage(
          etapa: 1,
          grupos: grupos,
          selecionados: [],
          preferencesService: widget.preferencesService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final rw = _rw(context, 1);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8D2AC),
              Color(0xFFEBDAB7),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: _rh(context, 32)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: _rh(context, 24)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'É UM GURU GASTRONÔMICO?',
                            style: TextStyle(
                              color: Color.fromARGB(255, 0, 0, 0),
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                              fontSize: 10,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: _rh(context, 6)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 28 * rw,
                                height: 1.25,
                                color: Colors.black,
                              ),
                              children: [
                                TextSpan(
                                  text: 'vote no',
                                  style: TextStyle(
                                    fontSize: 33 * rw,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                TextSpan(
                                  text: '\nseu favorito!',
                                  style: TextStyle(
                                    fontSize: 33 * rw,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.left,
                          ),
                        ),
                      ),
                      SizedBox(height: _rh(context, 6)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Últimos passos para garantir\ndescontos exclusivos nos seus\nrestaurantes favoritos',
                            style: TextStyle(
                              color: const Color.fromARGB(255, 0, 0, 0),
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                              fontSize: 13 * rw,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Image.asset(
                          'assets/images/vote.png',
                          width: size.width * 0.85,
                          fit: BoxFit.contain,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: _rw(context, 24)),
                        child: Text(
                          'Duis aute irure dolor in reprehenderit in\nvoluptate velit esse cillum dolore eu fugiat\nnulla pariatur. Excepteur sint occaecat\ncupidatat non proident.',
                          style: TextStyle(
                            color: const Color.fromARGB(255, 0, 0, 0),
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                            fontSize: 13 * rw,
                          ),
                          textAlign: TextAlign.left,
                        ),
                      ),
                      SizedBox(height: _rh(context, 24)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    _rw(context, 90), 0, _rw(context, 90), _rh(context, 24)),
                child: SizedBox(
                  width: double.infinity,
                  height: _rh(context, 48),
                  child: ElevatedButton(
                    onPressed: _loading ? null : _iniciar,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      padding: EdgeInsets.symmetric(vertical: _rh(context, 8)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(_rw(context, 14)),
                      ),
                      textStyle: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                        fontSize: 13 * rw,
                      ),
                    ),
                    child: _loading
                        ? SizedBox(
                            width: _rw(context, 24),
                            height: _rw(context, 24),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('iniciar'),
                              SizedBox(width: _rw(context, 10)),
                              Icon(Icons.chevron_right_rounded, size: _rw(context, 25)),
                            ],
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
