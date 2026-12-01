import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:carris_passageiro/utils/tap_feedback.dart';
import 'package:carris_passageiro/theme/colors.dart';
import 'package:carris_passageiro/api/auth_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/navigation/post_login_navigation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';

class RegisterPage extends StatefulWidget {
  final PreferencesService? preferencesService;

  const RegisterPage({
    super.key,
    this.preferencesService,
  });

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  bool _isLoading = false;
  bool _waitingForValidation = false;
  bool _stopPolling = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  late final AuthService _authService;
  late final PreferencesService _prefs;

  @override
  void initState() {
    super.initState();
    _prefs = widget.preferencesService ?? PreferencesService();
    if (widget.preferencesService == null) {
      _prefs.init();
    }
    _authService = AuthService(_prefs);
  }

  @override
  void dispose() {
    _stopPolling = true;
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _navigateAfterLogin() async {
    final onboardingService = OnboardingService(_prefs);
    final dest = await onboardingService.resolvePostLoginDestination();
    if (!mounted) return;
    navigateToPostLoginDestination(context, dest, _prefs);
  }

  Future<void> _checkValidatedOnce(String email) async {
    final result = await _authService.checkValidated(email);
    if (!mounted || _stopPolling) return;
    if (result.success) {
      _stopPolling = true;
      _navigateAfterLogin();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  Future<void> _startPollingForValidation(String email) async {
    const interval = Duration(milliseconds: 1500);
    const maxDuration = Duration(seconds: 120);
    final endTime = DateTime.now().add(maxDuration);

    await Future.delayed(const Duration(seconds: 1));
    if (_stopPolling || !mounted) return;
    var result = await _authService.checkValidated(email);
    if (_stopPolling || !mounted) return;
    if (result.success) {
      _stopPolling = true;
      if (mounted) _navigateAfterLogin();
      return;
    }

    while (!_stopPolling && DateTime.now().isBefore(endTime)) {
      await Future.delayed(interval);
      if (_stopPolling || !mounted) return;

      result = await _authService.checkValidated(email);
      if (_stopPolling || !mounted) return;

      if (result.success) {
        _stopPolling = true;
        if (mounted) _navigateAfterLogin();
        return;
      }
    }

    if (!mounted || _stopPolling) return;
    setState(() => _waitingForValidation = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Tempo esgotado. Solicite um novo link de acesso.',
        ),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Future<void> _registerAndSendLink() async {
    final nome = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (nome.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha nome e e-mail.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _prefs.init();
      final createResult = await _authService.createUser(nome: nome, email: email);

      if (!mounted) return;

      if (!createResult.success && !createResult.emailAlreadyExists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(createResult.message),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      final linkResult = await _authService.requestMagicLink(nome: nome, email: email);

      if (!mounted) return;

      if (linkResult.success) {
        setState(() {
          _isLoading = false;
          _waitingForValidation = true;
        });
        _startPollingForValidation(email);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(linkResult.message),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  void _cancelWaiting() {
    _stopPolling = true;
    setState(() => _waitingForValidation = false);
  }

  static double _rw(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.width / 390);
  static double _rh(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.height / 844);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final rw = _rw(context, 1);
    final translateY = _rh(context, 190);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Transform.translate(
              offset: Offset(0, translateY),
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
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: size.height * 0.65,
            child: ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(0),
                topRight: Radius.circular(0),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  color: Colors.white.withOpacity(0.7),
                  padding: EdgeInsets.symmetric(
                    vertical: _rh(context, 32),
                    horizontal: _rw(context, 32),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: _rh(context, 8)),
                        Text(
                          'CRIAR CONTA COM A CARRIS METROPOLITANA',
                          style: TextStyle(
                            fontSize: 13 * rw,
                            fontWeight: FontWeight.w400,
                            letterSpacing: 1.2,
                            color: Colors.black54,
                          ),
                        ),
                        SizedBox(height: _rh(context, 24)),
                        if (!_waitingForValidation) ...[
                          Text(
                            'Nome',
                            style: TextStyle(
                              fontSize: 14 * rw,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: _rh(context, 8)),
                          TextField(
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            decoration: InputDecoration(
                              hintText: 'Nome',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(_rw(context, 10)),
                                borderSide: const BorderSide(color: Colors.grey),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(_rw(context, 10)),
                                borderSide: const BorderSide(
                                  color: Colors.black,
                                  width: 2,
                                ),
                              ),
                            ),
                            onSubmitted: (_) {
                              FocusScope.of(context).requestFocus(_emailFocusNode);
                            },
                          ),
                          SizedBox(height: _rh(context, 16)),
                          Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 14 * rw,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: _rh(context, 8)),
                          TextField(
                            controller: _emailController,
                            focusNode: _emailFocusNode,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: 'Email',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(_rw(context, 10)),
                                borderSide: const BorderSide(color: Colors.grey),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(_rw(context, 10)),
                                borderSide: const BorderSide(
                                  color: Colors.black,
                                  width: 2,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _registerAndSendLink(),
                          ),
                          SizedBox(height: _rh(context, 24)),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : () { TapFeedback.tap(); _registerAndSendLink(); },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(_rw(context, 40)),
                                ),
                                padding: EdgeInsets.symmetric(vertical: _rh(context, 18)),
                              ),
                              child: _isLoading
                                  ? SizedBox(
                                      height: _rh(context, 20),
                                      width: _rw(context, 20),
                                      child: const CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      'Criar conta e enviar link',
                                      style: TextStyle(
                                        fontSize: 18 * rw,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 16)),
                          Center(
                            child: TextButton(
                              onPressed: () { TapFeedback.tap(); Navigator.pop(context); },
                                    child: Text(
                                'Já tem conta? Entrar',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 14 * rw,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          SizedBox(height: _rh(context, 16)),
                          Center(
                            child: SizedBox(
                              height: _rh(context, 40),
                              width: _rw(context, 40),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 20)),
                          Center(
                            child: Text(
                              'Abra o link que enviamos para o seu e-mail e valide no navegador.\nAssim que validar, continuamos automaticamente.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14 * rw,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 20)),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                TapFeedback.tap();
                                final email = _emailController.text.trim();
                                if (email.isNotEmpty) _checkValidatedOnce(email);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black,
                                side: const BorderSide(color: Colors.black),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(_rw(context, 40)),
                                ),
                                padding: EdgeInsets.symmetric(vertical: _rh(context, 14)),
                              ),
                              child: Text(
                                'Já validei — verificar agora',
                                style: TextStyle(
                                  fontSize: 15 * rw,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: _rh(context, 12)),
                          Center(
                            child: TextButton(
                              onPressed: () { TapFeedback.tap(); _cancelWaiting(); },
                              child: Text(
                                'Cancelar e pedir novo link',
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 14 * rw,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
