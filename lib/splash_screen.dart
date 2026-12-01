import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:carris_passageiro/api/auth_service.dart';
import 'package:carris_passageiro/api/onboarding_service.dart';
import 'package:carris_passageiro/login/login_page.dart';
import 'package:carris_passageiro/navigation/post_login_navigation.dart';
import 'package:carris_passageiro/services/preferences_service.dart';
import 'package:carris_passageiro/theme/colors.dart';
import 'package:carris_passageiro/onboarding/onboarding_animated_screen.dart';

class SplashScreen extends StatefulWidget {
  final PreferencesService preferencesService;

  const SplashScreen({
    super.key,
    required this.preferencesService,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;
  final AppLinks _appLinks = AppLinks();

  /// Extrai o token do URI (query ?token=xxx ou path /verify/TOKEN).
  String? _tokenFromUri(Uri? uri) {
    if (uri == null) return null;
    final fromQuery = uri.queryParameters['token'];
    if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
    final path = uri.pathSegments;
    if (path.length >= 2 && path[0] == 'verify' && path[1].isNotEmpty) return path[1];
    return null;
  }

  String? _tokenFromString(String? link) {
    if (link == null || link.isEmpty) return null;
    try {
      return _tokenFromUri(Uri.parse(link));
    } catch (_) {
      return null;
    }
  }

  /// Verifica o token na API, guarda sessão e navega (igual ao login normal).
  Future<bool> _tryVerifyAndNavigate(String token) async {
    final authService = AuthService(widget.preferencesService);
    final result = await authService.verifyToken(token);

    if (!mounted || _navigated) return false;

    if (!result.success) return false;

    _navigated = true;
    _navigateAfterLogin();
    return true;
  }

  Future<void> _navigateAfterLogin() async {
    final onboardingService = OnboardingService(widget.preferencesService);
    final dest = await onboardingService.resolvePostLoginDestination();
    if (!mounted || !_navigated) return;
    navigateToPostLoginDestination(context, dest, widget.preferencesService);
  }

  /// Tenta obter o token do link inicial (URI ou string) e, se existir, verifica e navega.
  Future<bool> _tryInitialLink() async {
    try {
      Uri? initialUri = await _appLinks.getInitialLink();
      String? token = initialUri != null ? _tokenFromUri(initialUri) : null;
      if (token == null || token.isEmpty) {
        final linkString = await _appLinks.getInitialLinkString();
        token = _tokenFromString(linkString);
      }
      if (token != null && token.isNotEmpty) {
        return await _tryVerifyAndNavigate(token);
      }
    } catch (_) {}
    return false;
  }

  Future<void> _checkLoginStatus() async {
    // 1) Token capturado no main() (cold start) — processar primeiro
    final pendingToken = await widget.preferencesService.getPendingVerifyToken();
    if (pendingToken != null && pendingToken.isNotEmpty) {
      await widget.preferencesService.setPendingVerifyToken(null);
      if (await _tryVerifyAndNavigate(pendingToken)) return;
    }
    if (!mounted || _navigated) return;

    // 2) Fallback: getInitialLink/getInitialLinkString no Splash
    if (await _tryInitialLink()) return;
    if (!mounted || _navigated) return;

    // 3) No Android o intent pode chegar atrasado; tentar várias vezes
    const delays = [300, 300, 400, 500];
    for (final ms in delays) {
      await Future.delayed(Duration(milliseconds: ms));
      if (!mounted || _navigated) return;
      if (await _tryInitialLink()) return;
      if (!mounted || _navigated) return;
    }

    if (!mounted || _navigated) return;

    final isLoggedIn = await widget.preferencesService.getIsLoggedIn();
    final hasSeenOnboarding =
        await widget.preferencesService.getHasSeenOnboarding();

    if (!mounted || _navigated) return;

    if (isLoggedIn) {
      // Validar sessão na API (ex.: utilizador ainda existe). Se 401, clearSession + redirect já feitos em validateSession.
      final authService = AuthService(widget.preferencesService);
      final sessionValid = await authService.validateSession();
      if (!mounted || _navigated) return;
      if (!sessionValid) {
        // Falha de rede ou token inválido (401 já redirecionou). Garantir logout e ir para login.
        if (mounted && !_navigated) {
          await widget.preferencesService.clearSession();
          _navigated = true;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => LoginPage(
                preferencesService: widget.preferencesService,
              ),
            ),
          );
        }
        return;
      }
      _navigated = true;
      final onboardingService = OnboardingService(widget.preferencesService);
      final dest = await onboardingService.resolvePostLoginDestination();
      if (!mounted || !_navigated) return;
      navigateToPostLoginDestination(context, dest, widget.preferencesService);
      return;
    }

    _navigated = true;
    if (!hasSeenOnboarding) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => OnboardingAnimatedScreen(
            onFinish: () async {
              await widget.preferencesService.setHasSeenOnboarding(true);
              // A navegação para LoginPage é feita pelo OnboardingAnimatedScreen
              // (context da splash já pode estar desmontado após pushReplacement).
            },
            preferencesService: widget.preferencesService,
          ),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LoginPage(
            preferencesService: widget.preferencesService,
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  static double _rw(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.width / 390);
  static double _rh(BuildContext context, double value) =>
      value * (MediaQuery.of(context).size.height / 844);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo_splash.png',
              width: _rw(context, 180),
              height: _rh(context, 180),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox.shrink();
              },
            ),
            SizedBox(height: _rh(context, 32)),
            const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
