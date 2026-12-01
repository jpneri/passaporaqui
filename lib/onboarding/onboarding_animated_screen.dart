import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:carris_passageiro/login/login_page.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class OnboardingAnimatedScreen extends StatefulWidget {
  final VoidCallback onFinish;
  final PreferencesService preferencesService;
  const OnboardingAnimatedScreen(
      {Key? key, required this.onFinish, required this.preferencesService})
      : super(key: key);

  @override
  State<OnboardingAnimatedScreen> createState() =>
      _OnboardingAnimatedScreenState();
}

class _OnboardingAnimatedScreenState extends State<OnboardingAnimatedScreen>
    with SingleTickerProviderStateMixin {
  int _step = 0;
  late AnimationController _controller;
  late Animation<double> _rotation;

  final List<Map<String, String>> _steps = [
    {
      'title': 'Explore\na cidade',
      'desc':
          'Lorem Ipsum is simply @dummy text of the printing and typesetting industry.',
    },
    {
      'title': 'Descubra\nnova cultura',
      'desc': 'Lorem Ipsum is simply @dummy text of the printing and typesetting industry.',
    },
    {
      'title': 'Aproveite\no transporte',
      'desc': 'Lorem Ipsum is simply @dummy text of the printing and typesetting industry.',
    },
  ];

  final List<double> _rotations = [0, 0.5, 1.0]; // Voltas (0°, 180°, 360°)

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _rotation = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_step < _steps.length - 1) {
      final double begin = _rotations[_step];
      final double end = _rotations[_step + 1];
      _rotation = Tween<double>(begin: begin, end: end).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      );
      _controller.forward(from: 0).then((_) {
        setState(() {
          _step++;
        });
      });
    } else {
      widget.onFinish();
    }
  }

  void _skip() {
    widget.onFinish();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => LoginPage(
          preferencesService: widget.preferencesService,
        ),
      ),
    );
  }

  static double _rw(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.width / 390);
  }

  static double _rh(BuildContext context, double value) {
    return value * (MediaQuery.of(context).size.height / 844);
  }

  @override
  Widget build(BuildContext context) {
    final stepData = _steps[_step];
    final size = MediaQuery.of(context).size;
    final rw = _rw(context, 1);

    final double eixoY = _rh(context, 190);
    final Offset eixoOffset = Offset(0, eixoY);

    return Scaffold(
      backgroundColor: const Color(0xFFD9D9D9),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform(
                  origin: eixoOffset,
                  alignment: Alignment.center,
                  transform: Matrix4.rotationZ(_rotation.value * math.pi),
                  child: child,
                );
              },
              child: Transform.translate(
                offset: Offset(0, eixoY),
                child: OverflowBox(
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: Image.asset(
                    'assets/images/globo.png',
                    width: size.width * 2,
                    height: size.height * 2,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),

          Align(
            alignment: Alignment.topRight,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.only(top: _rh(context, 16), right: _rw(context, 16)),
                child: GestureDetector(
                  onTap: () { TapFeedback.tap(); _skip(); },
                  child: Text('pular',
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16 * rw,
                          color: Colors.black54)),
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: size.height * 0.5,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
                child: Container(
                  width: double.infinity,
                  height: double.infinity,
                  color: const Color.fromARGB(255, 221, 221, 221).withOpacity(0.8),
                  padding: EdgeInsets.only(
                    top: _rh(context, 32),
                    bottom: _rh(context, 32),
                    left: _rw(context, 80),
                    right: _rw(context, 80),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(height: _rh(context, 20)),
                      Expanded(
                        child: SingleChildScrollView(
                          child: SizedBox(
                            width: _rw(context, 340),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: _rh(context, 24)),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder:
                                      (Widget child, Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                                  layoutBuilder: (currentChild, previousChildren) {
                                    return Stack(
                                      alignment: Alignment.topLeft,
                                      children: <Widget>[
                                        ...previousChildren,
                                        if (currentChild != null) currentChild,
                                      ],
                                    );
                                  },
                                  child: _buildTitle(_step, rw),
                                ),
                                SizedBox(height: _rh(context, 30)),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 400),
                                  transitionBuilder:
                                      (Widget child, Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                                  layoutBuilder: (currentChild, previousChildren) {
                                    return Stack(
                                      alignment: Alignment.topLeft,
                                      children: <Widget>[
                                        ...previousChildren,
                                        if (currentChild != null) currentChild,
                                      ],
                                    );
                                  },
                                  child: Text(
                                    stepData['desc']!,
                                    key: ValueKey<String>(stepData['desc']!),
                                    textAlign: TextAlign.left,
                                    style: TextStyle(
                                      fontSize: 15 * rw,
                                      color: const Color(0xFF1F252C),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: _rh(context, 40)),
                      SizedBox(
                        width: _rw(context, 340),
                        child: _step < _steps.length - 1
                            ? OutlinedButton(
                                onPressed: () { TapFeedback.tap(); _nextStep(); },
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(_rw(context, 16)),
                                  ),
                                  side: const BorderSide(
                                      color: Colors.black, width: 1),
                                  padding: EdgeInsets.symmetric(vertical: _rh(context, 16)),
                                ),
                                child: Text(
                                  'próximo',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 16 * rw,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              )
                            : ElevatedButton(
                                onPressed: () {
                                  TapFeedback.tap();
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (context) => LoginPage(
                                        preferencesService:
                                            widget.preferencesService,
                                      ),
                                    ),
                                  );
                                  widget.onFinish();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFD600),
                                  elevation: 0,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(_rw(context, 16)),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                      vertical: _rh(context, 13), horizontal: _rw(context, 24)),
                                ),
                                child: Text(
                                  'começar',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 14 * rw,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            top: size.height * 0.39,
            left: 0,
            right: size.width * 0.35,
            child: Center(
              child: Image.asset(
                'assets/images/logo-passa.png',
                height: size.height * 0.21,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(int step, double rw) {
    switch (step) {
      case 0:
        return RichText(
          key: const ValueKey('titulo0'),
          textAlign: TextAlign.left,
          text: TextSpan(
            style: TextStyle(fontSize: 36 * rw, color: Colors.black, height: 1.2),
            children: [
              const TextSpan(
                  text: 'explore\n',
                  style: TextStyle(fontWeight: FontWeight.w400)),
              const TextSpan(
                  text: 'a ',
                  style: TextStyle(fontWeight: FontWeight.w400)),
              const TextSpan(
                  text: 'cidade',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        );
      case 1:
        return RichText(
          key: const ValueKey('titulo1'),
          textAlign: TextAlign.left,
          text: TextSpan(
            style: TextStyle(fontSize: 32 * rw, color: Colors.black, height: 1.2),
            children: [
              const TextSpan(
                  text: 'conheça\n',
                  style: TextStyle(fontWeight: FontWeight.w300)),
              const TextSpan(
                  text: 'novos sítios',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        );
      case 2:
        return RichText(
          key: const ValueKey('titulo2'),
          textAlign: TextAlign.left,
          text: TextSpan(
            style: TextStyle(fontSize: 32 * rw, color: Colors.black, height: 1.2),
            children: [
              const TextSpan(
                  text: 'conquiste\n',
                  style: TextStyle(fontWeight: FontWeight.w300)),
              const TextSpan(
                  text: 'espaços',
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
